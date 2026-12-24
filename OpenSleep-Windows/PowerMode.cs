using System;
using System.ComponentModel;
using System.IO;
using System.Runtime.InteropServices;

// A request prevents idle sleep. Closing the lid is a separate per-plan setting.
internal sealed class PowerMode
{
    const uint Continuous = 0x80000000;
    const uint SystemRequired = 1;
    static readonly Guid Buttons = new Guid("4f971e89-eebd-4455-a8de-9e59040e7347");
    static readonly Guid Lid = new Guid("5ca83367-6e45-459f-a27b-476b1d01c936");
    readonly string recoveryPath = Path.Combine(
        Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
        "OpenSleep", "lid-settings-v1.txt");

    [DllImport("kernel32.dll")]
    static extern uint SetThreadExecutionState(uint flags);
    [DllImport("kernel32.dll")]
    static extern IntPtr LocalFree(IntPtr pointer);
    [DllImport("powrprof.dll")]
    static extern uint PowerGetActiveScheme(IntPtr root, out IntPtr scheme);
    [DllImport("powrprof.dll")]
    static extern uint PowerSetActiveScheme(IntPtr root, ref Guid scheme);
    [DllImport("powrprof.dll")]
    static extern uint PowerReadACValueIndex(IntPtr root, ref Guid plan, ref Guid group, ref Guid setting, out uint value);
    [DllImport("powrprof.dll")]
    static extern uint PowerReadDCValueIndex(IntPtr root, ref Guid plan, ref Guid group, ref Guid setting, out uint value);
    [DllImport("powrprof.dll")]
    static extern uint PowerWriteACValueIndex(IntPtr root, ref Guid plan, ref Guid group, ref Guid setting, uint value);
    [DllImport("powrprof.dll")]
    static extern uint PowerWriteDCValueIndex(IntPtr root, ref Guid plan, ref Guid group, ref Guid setting, uint value);

    public bool Active { get; private set; }
    Guid plan;
    uint ac, dc;

    static void Check(uint code)
    {
        if (code != 0) throw new Win32Exception((int)code);
    }

    static Guid CurrentPlan()
    {
        IntPtr pointer;
        Check(PowerGetActiveScheme(IntPtr.Zero, out pointer));
        try { return (Guid)Marshal.PtrToStructure(pointer, typeof(Guid)); }
        finally { LocalFree(pointer); }
    }

    uint Read(bool plugged)
    {
        Guid group = Buttons, setting = Lid;
        uint value;
        Check(plugged
            ? PowerReadACValueIndex(IntPtr.Zero, ref plan, ref group, ref setting, out value)
            : PowerReadDCValueIndex(IntPtr.Zero, ref plan, ref group, ref setting, out value));
        return value;
    }

    void Write(bool plugged, uint value)
    {
        Guid group = Buttons, setting = Lid;
        Check(plugged
            ? PowerWriteACValueIndex(IntPtr.Zero, ref plan, ref group, ref setting, value)
            : PowerWriteDCValueIndex(IntPtr.Zero, ref plan, ref group, ref setting, value));
    }

    void Apply()
    {
        if (CurrentPlan() == plan) Check(PowerSetActiveScheme(IntPtr.Zero, ref plan));
    }

    // Only undo settings still set to "Do nothing". Keep subsequent user changes.
    public void Recover()
    {
        if (!File.Exists(recoveryPath)) return;
        string[] fields = File.ReadAllLines(recoveryPath);
        if (fields.Length != 3 || !Guid.TryParse(fields[0], out plan) ||
            !uint.TryParse(fields[1], out ac) || !uint.TryParse(fields[2], out dc) ||
            ac > 3 || dc > 3) throw new InvalidDataException(recoveryPath);
        if (ac != 0 && Read(true) == 0) Write(true, ac);
        if (dc != 0 && Read(false) == 0) Write(false, dc);
        Apply();
        File.Delete(recoveryPath);
    }

    public void Enable()
    {
        if (Active) return;
        Recover();
        plan = CurrentPlan();
        ac = Read(true);
        dc = Read(false);
        if (ac > 3 || dc > 3) throw new InvalidOperationException("Unknown lid action");
        Directory.CreateDirectory(Path.GetDirectoryName(recoveryPath));
        string temp = recoveryPath + ".tmp";
        File.WriteAllLines(temp, new[] { plan.ToString(), ac.ToString(), dc.ToString() });
        File.Move(temp, recoveryPath);
        try {
            if (ac != 0) Write(true, 0);
            if (dc != 0) Write(false, 0);
            Apply();
            if (CurrentPlan() != plan || SetThreadExecutionState(Continuous | SystemRequired) == 0)
                throw new InvalidOperationException("Power request failed");
            Active = true;
        } catch {
            Recover();
            throw;
        }
    }

    public bool PlanChanged() { return Active && CurrentPlan() != plan; }

    public void Disable()
    {
        Recover();
        if (Active && SetThreadExecutionState(Continuous) == 0)
            throw new InvalidOperationException("Power request failed");
        Active = false;
    }
}