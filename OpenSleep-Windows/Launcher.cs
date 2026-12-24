using System;
using System.IO;
using System.Reflection;
using System.Management.Automation;
using System.Management.Automation.Runspaces;
using System.Threading;
using System.Windows.Forms;

[assembly: AssemblyTitle("OpenSleep")]
[assembly: AssemblyProduct("OpenSleep for Windows 11")]
[assembly: AssemblyVersion("1.6.0.0")]
[assembly: AssemblyCopyright("Copyright (c) 2026 Nth-std, MIT")]

internal static class Launcher
{
    [STAThread]
    private static int Main()
    {
        try
        {
            Directory.SetCurrentDirectory(Environment.SystemDirectory);
            string source;
            using (var stream = Assembly.GetExecutingAssembly().GetManifestResourceStream("OpenSleep.ps1"))
            using (var reader = new StreamReader(stream))
                source = reader.ReadToEnd();

            using (var runspace = RunspaceFactory.CreateRunspace())
            {
                runspace.ApartmentState = ApartmentState.STA;
                runspace.ThreadOptions = PSThreadOptions.UseCurrentThread;
                runspace.Open();
                using (var shell = PowerShell.Create())
                {
                    shell.Runspace = runspace;
                    shell.AddScript(source).Invoke();
                    if (shell.HadErrors)
                        throw new InvalidOperationException(shell.Streams.Error[0].ToString());
                }
            }
            return 0;
        }
        catch (Exception ex)
        {
            MessageBox.Show(ex.Message, "OpenSleep", MessageBoxButtons.OK, MessageBoxIcon.Error);
            return 1;
        }
    }
}