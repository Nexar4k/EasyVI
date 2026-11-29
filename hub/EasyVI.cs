// EasyVI.exe - opens the EasyVI Hub inside this program (so Windows shows the EVI icon
// in the taskbar and Task Manager). Compiled on your PC by the hub with Windows' own
// C# compiler. It only runs hub\Hub.ps1 from its own folder.
using System;
using System.IO;
using System.Text;
using System.Threading;
using System.Windows.Forms;
using System.Management.Automation;
using System.Management.Automation.Runspaces;

static class EasyVIHub
{
    [STAThread]
    static int Main()
    {
        string root = AppDomain.CurrentDomain.BaseDirectory;
        string hub = Path.Combine(Path.Combine(root, "hub"), "Hub.ps1");
        if (!File.Exists(hub))
        {
            MessageBox.Show("Cannot find " + hub + "\nKeep EasyVI.exe in the EasyVI folder.", "EasyVI");
            return 1;
        }

        bool first;
        using (Mutex once = new Mutex(true, "EasyVI.Hub.SingleInstance", out first))
        {
            if (!first)
            {
                MessageBox.Show("EasyVI Hub is already open.", "EasyVI");
                return 0;
            }
            try
            {
                InitialSessionState iss = InitialSessionState.CreateDefault();
                iss.ExecutionPolicy = Microsoft.PowerShell.ExecutionPolicy.Bypass;   // this program only
                using (Runspace rs = RunspaceFactory.CreateRunspace(iss))
                {
                    rs.ApartmentState = ApartmentState.STA;           // Windows Forms needs STA
                    rs.ThreadOptions = PSThreadOptions.UseCurrentThread;
                    rs.Open();
                    using (PowerShell ps = PowerShell.Create())
                    {
                        ps.Runspace = rs;
                        ps.AddCommand(hub);
                        ps.Invoke();
                        if (ps.Streams.Error.Count > 0)
                        {
                            StringBuilder sb = new StringBuilder();
                            foreach (ErrorRecord e in ps.Streams.Error) { sb.AppendLine(e.ToString()); }
                            string logs = Path.Combine(root, "logs");
                            Directory.CreateDirectory(logs);
                            File.WriteAllText(Path.Combine(logs, "exe-errors.log"), sb.ToString());
                        }
                    }
                }
            }
            catch (Exception ex)
            {
                MessageBox.Show("EasyVI Hub could not start:\n\n" + ex.Message, "EasyVI");
                return 1;
            }
        }
        return 0;
    }
}
