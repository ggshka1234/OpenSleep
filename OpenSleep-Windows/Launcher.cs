using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Globalization;
using System.IO;
using System.Reflection;
using System.Threading;
using System.Windows;
using System.Windows.Automation;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Markup;
using System.Windows.Media;
using System.Windows.Media.Effects;
using System.Windows.Media.Imaging;
using Ellipse = System.Windows.Shapes.Ellipse;
using System.Windows.Threading;
using Forms = System.Windows.Forms;

[assembly: AssemblyTitle("OpenSleep")]
[assembly: AssemblyProduct("OpenSleep for Windows 11")]
[assembly: AssemblyVersion("1.6.1.0")]
[assembly: AssemblyCopyright("Copyright (c) 2026 Nth-std, MIT")]

internal sealed class Launcher
{
    readonly Window window;
    readonly PowerMode power = new PowerMode();
    readonly Dictionary<string,string> labels = new Dictionary<string,string>();
    readonly DispatcherTimer timer = new DispatcherTimer();
    readonly Stopwatch elapsed = new Stopwatch();
    TimeSpan duration;

    [STAThread]
    private static int Main()
    {
        using (var instance = new Mutex(false, @"Local\OpenSleep.Lid"))
        {
            try {
                try { if (!instance.WaitOne(0)) return 0; }
                catch (AbandonedMutexException) { }
                try { new Launcher().Run(); }
                finally { instance.ReleaseMutex(); }
                return 0;
            } catch (Exception ex) {
                MessageBox.Show(ex.Message, "OpenSleep", MessageBoxButton.OK, MessageBoxImage.Error);
                return 1;
            }
        }
    }

    static Stream Asset(string name)
    {
        return Assembly.GetExecutingAssembly().GetManifestResourceStream(name);
    }

    T Control<T>(string name) where T : FrameworkElement
    {
        var item = window.FindName(name) as T;
        if (item == null) throw new InvalidDataException(name);
        return item;
    }

    void Bind(string name, Action click, string tooltip = null)
    {
        var button = Control<Button>(name);
        button.Click += delegate { click(); };
        if (tooltip == null) return;
        button.ToolTip = tooltip;
        AutomationProperties.SetName(button, tooltip);
    }

    Launcher()
    {
        string lang = CultureInfo.CurrentUICulture.TwoLetterISOLanguageName;
        int column = lang == "ru" ? 1 : lang == "es" ? 2 : 3;
        using (var reader = new StreamReader(Asset("Strings.tsv")))
        {
            string line;
            while ((line = reader.ReadLine()) != null) {
                string[] fields = line.Split('\t');
                labels.Add(fields[0], fields[column].Replace("\\n", "\n"));
            }
        }
        using (var layout = Asset("Window.xaml"))
            window = (Window)XamlReader.Load(layout);
        using (var stream = Asset("Twilight.png")) {
            var image = new BitmapImage();
            image.BeginInit();
            image.CacheOption = BitmapCacheOption.OnLoad;
            image.StreamSource = stream;
            image.EndInit();
            image.Freeze();
            Control<Image>("Wallpaper").Source = image;
        }
        using (var stream = Asset("OpenSleep.ico"))
        using (var icon = new System.Drawing.Icon(stream, 64, 64))
            window.Icon = System.Windows.Interop.Imaging.CreateBitmapSourceFromHIcon(
                icon.Handle, Int32Rect.Empty, BitmapSizeOptions.FromEmptyOptions());

        Control<TextBlock>("Warning").Text = labels["warn"];
        Control<TextBlock>("TimerTitle").Text = labels["timer"];
        Control<TextBlock>("Unit").Text = labels["min"];
        Bind("Toggle", delegate { if (power.Active) TurnOff(); else TurnOn(); });
        Bind("Quit", window.Close, labels["close"]);
        Bind("Minimize", delegate { window.WindowState = WindowState.Minimized; }, labels["minimize"]);
        Bind("Expand", ToggleSize, labels["expand"]);
        Bind("Help", delegate { MessageBox.Show(window, labels["about"], "OpenSleep"); }, labels["help"]);
        Control<Grid>("TitleBar").MouseLeftButtonDown += delegate(object sender, MouseButtonEventArgs e) {
            if (e.ClickCount == 2) ToggleSize();
            else if (window.WindowState == WindowState.Normal) window.DragMove();
        };
        window.PreviewKeyDown += delegate(object sender, KeyEventArgs e) {
            if (e.Key == Key.F11 || (e.Key == Key.Escape && window.WindowState == WindowState.Maximized)) {
                ToggleSize();
                e.Handled = true;
            }
        };

        Preset("Short", 15);
        Preset("Medium", 30);
        Preset("Long", 60);
        var minutes = Control<TextBox>("Minutes");
        minutes.ToolTip = labels["custom"];
        AutomationProperties.SetName(minutes, labels["custom"]);
        minutes.GotKeyboardFocus += delegate { minutes.SelectAll(); };
        minutes.KeyDown += delegate(object sender, KeyEventArgs e) {
            if (e.Key == Key.Return) { e.Handled = true; Custom(); }
        };
        Bind("Start", Custom, labels["timer"]);
        Bind("Cancel", Cancel, labels["cancel"]);
        timer.Interval = TimeSpan.FromSeconds(1);
        timer.Tick += delegate { Tick(); };
        window.Closing += delegate(object sender, System.ComponentModel.CancelEventArgs e) {
            if (power.Active) e.Cancel = !TurnOff();
        };
    }

    void Run()
    {
        power.Recover();
        Refresh();
        window.Width = Math.Min(800, SystemParameters.WorkArea.Width);
        window.Height = Math.Min(780, SystemParameters.WorkArea.Height);
        window.Loaded += delegate { window.WindowState = WindowState.Maximized; };
        try { window.ShowDialog(); }
        finally { if (power.Active) power.Disable(); }
    }

    void ToggleSize()
    {
        if (window.WindowState == WindowState.Maximized) {
            window.WindowState = WindowState.Normal;
            window.ResizeMode = ResizeMode.CanResizeWithGrip;
        } else {
            window.ResizeMode = ResizeMode.CanMinimize;
            window.WindowState = WindowState.Maximized;
        }
    }

    void Refresh()
    {
        bool on = power.Active;
        Control<TextBlock>("Action").Text = labels[on ? "off" : "on"];
        Control<TextBlock>("Status").Text = labels[on ? "act" : "inact"];
        Control<TextBlock>("Hint").Text = labels[on ? "hintOn" : "hintOff"];
        Control<Ellipse>("Dot").Fill = on ? Brushes.Aquamarine : Brushes.Lavender;
        Control<Border>("Badge").Background = new SolidColorBrush(on
            ? Color.FromArgb(53,74,229,177) : Color.FromArgb(34,198,206,255));
        Control<Ellipse>("Orb").Fill = (Brush)window.Resources[on ? "Awake" : "Rest"];
        Control<FrameworkElement>("Stars").Visibility = on ? Visibility.Hidden : Visibility.Visible;
        var button = Control<Button>("Toggle");
        button.Background = (Brush)window.Resources[on ? "StopBrush" : "StartBrush"];
        var shadow = ((DropShadowEffect)button.Effect).Clone();
        shadow.Color = on ? Color.FromRgb(222,64,88) : Color.FromRgb(0,153,132);
        button.Effect = shadow;
        AutomationProperties.SetName(button, Control<TextBlock>("Action").Text);
        Control<TextBlock>("Note").Text = labels[elapsed.IsRunning ? "note" : "lidNote"];
        Control<StackPanel>("Running").Visibility = elapsed.IsRunning ? Visibility.Visible : Visibility.Collapsed;
        Control<Grid>("Choices").Visibility = elapsed.IsRunning ? Visibility.Collapsed : Visibility.Visible;
    }

    void Error(Exception ex)
    {
        MessageBox.Show(window, labels["err"] + "\n" + ex.Message, "OpenSleep",
                        MessageBoxButton.OK, MessageBoxImage.Error);
    }

    bool TurnOn()
    {
        if (!power.Active) {
            try { power.Enable(); }
            catch (Exception ex) { Error(ex); return false; }
            timer.Start();
            Refresh();
        }
        return true;
    }

    bool TurnOff()
    {
        Cancel();
        try { power.Disable(); }
        catch (Exception ex) { Error(ex); return false; }
        timer.Stop();
        Refresh();
        return true;
    }

    void Preset(string name, int minutes)
    {
        Control<Button>(name).Content = minutes + " " + labels["min"];
        Bind(name, delegate { Start(minutes); });
    }

    void Custom()
    {
        int value;
        var box = Control<TextBox>("Minutes");
        if (!int.TryParse(box.Text, out value) || value < 1 || value > 720) {
            Control<TextBlock>("Note").Text = labels["range"];
            box.Focus();
            box.SelectAll();
            return;
        }
        Start(value);
    }

    void Start(int minutes)
    {
        if (!TurnOn()) return;
        duration = TimeSpan.FromMinutes(minutes);
        elapsed.Restart();
        Refresh();
        Tick();
    }

    void Cancel()
    {
        elapsed.Reset();
        Refresh();
    }

    void Tick()
    {
        try {
            if (power.PlanChanged()) {
                TurnOff();
                return;
            }
        } catch (Exception ex) {
            timer.Stop();
            TurnOff();
            Error(ex);
            return;
        }
        if (!elapsed.IsRunning) return;
        int left = (int)Math.Ceiling((duration - elapsed.Elapsed).TotalSeconds);
        if (left > 0) {
            Control<TextBlock>("Countdown").Text = String.Format("{0:D2}:{1:D2}", left / 60, left % 60);
        } else if (TurnOff() && !Forms.Application.SetSuspendState(Forms.PowerState.Suspend, false, false)) {
            MessageBox.Show(window, labels["sleepError"], "OpenSleep");
        }
    }
}