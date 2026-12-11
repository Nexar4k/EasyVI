// EasyVI.exe - starts the EasyVI Hub (hub\Hub.ps1) with Windows PowerShell, with no console
// window, and stays open while the hub is open (so only one hub runs at a time).
// Compiled on your PC by the hub with Windows' own C# compiler. It only runs hub\Hub.ps1
// from its own folder; it downloads nothing and changes nothing else.
using System;
using System.Diagnostics;
using System.IO;
using System.Threading;
using System.Windows.Forms;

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
        string ps = Path.Combine(Environment.SystemDirectory, @"WindowsPowerShell\v1.0\powershell.exe");
        if (!File.Exists(ps))
        {
            MessageBox.Show("Windows PowerShell was not found:\n" + ps, "EasyVI");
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
                // -ExecutionPolicy Bypass applies to this one PowerShell process only (the hub's
                // scripts are not signed); Windows' own setting is not changed.
                ProcessStartInfo si = new ProcessStartInfo(ps,
                    "-NoProfile -NoLogo -STA -ExecutionPolicy Bypass -File \"" + hub + "\"");
                si.UseShellExecute = false;
                si.CreateNoWindow = true;
                si.WorkingDirectory = root;
                si.RedirectStandardError = true;
                DateTime started = DateTime.Now;
                using (Process p = Process.Start(si))
                {
                    string err = p.StandardError.ReadToEnd();      // returns when the hub closes
                    p.WaitForExit();
                    if (err.Trim().Length > 0)
                    {
                        string logs = Path.Combine(root, "logs");
                        Directory.CreateDirectory(logs);
                        File.WriteAllText(Path.Combine(logs, "exe-errors.log"), err);
                        if (p.ExitCode != 0 && (DateTime.Now - started).TotalSeconds < 20)
                        {
                            MessageBox.Show("EasyVI Hub could not start. Details are in logs\\exe-errors.log.", "EasyVI");
                            return 1;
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
