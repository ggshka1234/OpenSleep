# OpenSleep for Windows
# Keeps the laptop awake even with the lid closed; UI language follows Windows (RU/EN/ES).
# Windows 11, Windows PowerShell 5.1
$ErrorActionPreference = 'Stop'
$instance = [Threading.Mutex]::new($false, 'Local\OpenSleep.Lid')
try { $acquired = $instance.WaitOne(0) }
catch [Threading.AbandonedMutexException] { $acquired = $true }
if (-not $acquired) { return }

Add-Type -AssemblyName System.Windows.Forms, PresentationFramework, PresentationCore, WindowsBase

# --- SetThreadExecutionState: blocks idle sleep while ON ---
$api = Add-Type -MemberDefinition '[DllImport("kernel32.dll")] public static extern uint SetThreadExecutionState(uint eFlags);' -Name 'Power' -Namespace 'Win32' -PassThru
$ES_ON  = [uint32]2147483649  # ES_CONTINUOUS | ES_SYSTEM_REQUIRED
$ES_OFF = [uint32]2147483648  # ES_CONTINUOUS (reset)

$T = switch ([Globalization.CultureInfo]::CurrentUICulture.TwoLetterISOLanguageName) {
    'ru' { @{
        on='Включить'; off='Выключить'; act='Режим активен'; inact='Режим выключен'
        hintOn="Ноутбук продолжит работать`nдаже с закрытой крышкой"
        hintOff="Включите режим, чтобы ноутбук не засыпал`nпри закрытии крышки и бездействии"
        warn='Не оставляйте работающий ноутбук в сумке'
        timer='Таймер сна'; min='мин'; custom='Свои минуты'; cancel='Отменить таймер'
        err='Не удалось изменить настройки питания. Проверьте текущую схему питания.'
        sleepError='Windows не удалось перевести компьютер в сон.'
        lidNote='После выключения вернутся настройки крышки'
        note='По таймеру ноутбук уснёт даже с открытой крышкой'
        range='Введите от 1 до 720 минут'
        close='Закрыть'; minimize='Свернуть'; expand='На весь экран / в окно (F11)'; help='Справка'
        about="Зелёная кнопка вверху переключает размер окна. F11 переключает полноэкранный режим, Esc возвращает окно.`n`nТаймер включает режим и переводит компьютер в сон по окончании отсчёта. Отмена останавливает только таймер.`n`nЗакройте окно или выключите режим, чтобы вернуть прежние настройки крышки."
    } }
    'es' { @{
        on='Activar'; off='Desactivar'; act='Modo activo'; inact='Modo inactivo'
        hintOn='El portátil sigue funcionando con la tapa cerrada'
        hintOff='Activa el modo para evitar la suspensión por inactividad o al cerrar la tapa'
        warn='No guardes el portátil encendido en una bolsa'
        timer='Temporizador'; min='min'; custom='Minutos'; cancel='Cancelar temporizador'
        err='No se pudo cambiar la configuración de energía'
        sleepError='Windows no pudo suspender el equipo.'
        lidNote='Al desactivar se restauran los ajustes de la tapa'
        note='El equipo se suspenderá incluso con la tapa abierta'
        range='Introduce entre 1 y 720 minutos'
        close='Cerrar'; minimize='Minimizar'; expand='Pantalla completa / ventana (F11)'; help='Ayuda'
        about="F11 cambia la vista. Esc sale de pantalla completa.`n`nEl temporizador activa el modo y suspende el equipo al terminar. Cancelar solo detiene la cuenta atrás. Desactiva el modo o cierra la ventana para restaurar los ajustes de la tapa."
    } }
    default { @{
        on='Turn on'; off='Turn off'; act='Mode active'; inact='Mode off'
        hintOn='Your laptop stays awake even with the lid closed'
        hintOff='Turn on to prevent sleep when idle or when you close the lid'
        warn='Keep your running laptop out of your bag'
        timer='Sleep timer'; min='min'; custom='Custom minutes'; cancel='Cancel timer'
        err='Could not change power settings'
        sleepError='Windows could not suspend your computer.'
        lidNote='Turning off restores your previous lid settings'
        note='The timer puts your laptop to sleep even with the lid open'
        range='Enter 1 to 720 minutes'
        close='Close'; minimize='Minimize'; expand='Full screen / window (F11)'; help='Help'
        about="F11 toggles full screen. Esc returns to windowed mode.`n`nThe timer activates the mode and puts your computer to sleep when it ends. Cancel stops only the countdown. Turn off or close the window to restore your original lid settings."
    } }
}

# --- power state ---
$script:isOn = $false
$script:previous = $null
function Invoke-PowerCfg {
    $result = & "$env:SystemRoot\System32\powercfg.exe" @args
    if ($LASTEXITCODE -ne 0) { throw 'powercfg failed' }
    $result
}
function Get-Plan {
    $id = [regex]::Match((Invoke-PowerCfg /getactivescheme), '[0-9a-fA-F-]{36}')
    if (!$id.Success) { throw 'Unknown power scheme' }
    $id.Value
}
function Apply-Plan {
    if ((Get-Plan) -eq $script:previous.Plan) {
        Invoke-PowerCfg /setactive $script:previous.Plan | Out-Null
    }
}
function Restore-Lid {
    if (!$script:previous) { return }
    $old = $script:previous
    if ($old.AC) { Invoke-PowerCfg /setacvalueindex $old.Plan SUB_BUTTONS LIDACTION $old.AC | Out-Null }
    if ($old.DC) { Invoke-PowerCfg /setdcvalueindex $old.Plan SUB_BUTTONS LIDACTION $old.DC | Out-Null }
    Apply-Plan
    $script:previous = $null
}
function Set-On {
    try {
        $plan = Get-Plan
        $data = Invoke-PowerCfg /qh $plan SUB_BUTTONS LIDACTION
        $values = [regex]::Matches(($data -join "`n"), '0x[0-9a-fA-F]+')
        if ($values.Count -ne 2) { throw 'Unknown lid settings' }
        $script:previous = @{
            Plan = $plan
            AC = [Convert]::ToInt32($values[0].Value, 16)
            DC = [Convert]::ToInt32($values[1].Value, 16)
        }
        if ($script:previous.AC) { Invoke-PowerCfg /setacvalueindex $plan SUB_BUTTONS LIDACTION 0 | Out-Null }
        if ($script:previous.DC) { Invoke-PowerCfg /setdcvalueindex $plan SUB_BUTTONS LIDACTION 0 | Out-Null }
        Apply-Plan
        if (!$api::SetThreadExecutionState($ES_ON)) { throw 'Power request failed' }
        $script:isOn = $true
    } catch {
        Set-Off
        [System.Windows.Forms.MessageBox]::Show($T.err, 'OpenSleep') | Out-Null
    }
    Update-Ui
}
function Set-Off {
    Stop-Timer
    try {
        Restore-Lid
        $api::SetThreadExecutionState($ES_OFF) | Out-Null
        $script:isOn = $false
    } catch {
        $script:isOn = $true
        [System.Windows.Forms.MessageBox]::Show($T.err, 'OpenSleep') | Out-Null
    }
    Update-Ui
}

# Window and timer
# Read the same assets from the portable folder or the EXE resources.
function Open-Asset([string]$name) {
    if ($PSScriptRoot) {
        return [IO.File]::OpenRead((Join-Path $PSScriptRoot $name))
    }
    [Reflection.Assembly]::GetEntryAssembly().GetManifestResourceStream($name)
}

$layout = Open-Asset 'Window.xaml'
try { $window = [Windows.Markup.XamlReader]::Load($layout) }
finally { $layout.Dispose() }
$icon = Open-Asset 'OpenSleep.ico'
try {
    $appIcon = [Drawing.Icon]::new($icon, 64, 64)
    $window.Icon = [Windows.Interop.Imaging]::CreateBitmapSourceFromHIcon(
        $appIcon.Handle, [Windows.Int32Rect]::Empty, [Windows.Media.Imaging.BitmapSizeOptions]::FromEmptyOptions())
} finally {
    if ($appIcon) { $appIcon.Dispose() }
    $icon.Dispose()
}
$stream = Open-Asset 'Twilight.png'
try {
    $image = [Windows.Media.Imaging.BitmapImage]::new()
    $image.BeginInit()
    $image.CacheOption = 'OnLoad'
    $image.StreamSource = $stream
    $image.EndInit()
    $image.Freeze()
    $window.FindName('Wallpaper').Source = $image
} finally {
    $stream.Dispose()
}

$ui = @{}
$names = @(
    'Warning','TimerTitle','Unit','Short','Medium','Long','Quit','Minimize','Expand','Help',
    'Minutes','Start','Cancel','Action','Status','Dot','Badge','Hint','Orb','Stars','Toggle',
    'Note','Running','Choices','Countdown','TitleBar'
)
foreach ($name in $names) { $ui[$name] = $window.FindName($name) }
$ui.Warning.Text = $T.warn
$ui.TimerTitle.Text = $T.timer
$ui.Unit.Text = $T.min
$ui.Short.Content = "15 $($T.min)"
$ui.Medium.Content = "30 $($T.min)"
$ui.Long.Content = "60 $($T.min)"
foreach ($name in @('Quit','Minimize','Expand','Help','Minutes','Start','Cancel')) {
    $label = switch ($name) {
        'Quit' { $T.close }
        'Minutes' { $T.custom }
        'Start' { $T.timer }
        default { $T[$name] }
    }
    $ui[$name].ToolTip = $label
    [Windows.Automation.AutomationProperties]::SetName($ui[$name], $label)
}
function Update-Ui {
    if ($script:isOn) {
        $ui.Action.Text = $T.off
        $ui.Status.Text = $T.act
        $ui.Dot.Fill = '#59FAC4'
        $ui.Badge.Background = '#354AE5B1'
        $ui.Hint.Text = $T.hintOn
        $ui.Orb.Fill = $window.Resources['Awake']
        $ui.Stars.Visibility = 'Hidden'
        $ui.Toggle.Background = $window.Resources['StopBrush']
        $ui.Toggle.Effect.Color = '#DE4058'
    } else {
        $ui.Action.Text = $T.on
        $ui.Status.Text = $T.inact
        $ui.Dot.Fill = '#D3DAFF'
        $ui.Badge.Background = '#22C6CEFF'
        $ui.Hint.Text = $T.hintOff
        $ui.Orb.Fill = $window.Resources['Rest']
        $ui.Stars.Visibility = 'Visible'
        $ui.Toggle.Background = $window.Resources['StartBrush']
        $ui.Toggle.Effect.Color = '#009984'
    }
    $ui.Note.Text = if ($timer.IsEnabled) { $T.note } else { $T.lidNote }
}
function Stop-Timer {
    $timer.Stop()
    $ui.Running.Visibility = 'Collapsed'
    $ui.Choices.Visibility = 'Visible'
    $ui.Note.Text = $T.lidNote
}
function Update-Countdown {
    $remaining = [math]::Ceiling(($script:deadline - [DateTime]::UtcNow).TotalSeconds)
    if ($remaining -le 0) {
        Set-Off
        if (!$script:isOn -and ![Windows.Forms.Application]::SetSuspendState('Suspend', $false, $false)) {
            [Windows.MessageBox]::Show($window, $T.sleepError, 'OpenSleep') | Out-Null
        }
        return
    }
    $ui.Countdown.Text = '{0:D2}:{1:D2}' -f [int][math]::Floor($remaining / 60), [int]($remaining % 60)
}
function Start-Timer([int]$minutes) {
    if (!$script:isOn) { Set-On }
    if (!$script:isOn) { return }
    $script:deadline = [DateTime]::UtcNow.AddMinutes($minutes)
    $ui.Running.Visibility = 'Visible'
    $ui.Choices.Visibility = 'Collapsed'
    $timer.Start()
    Update-Countdown
    Update-Ui
}
function Start-Custom {
    $minutes = 0
    if (![int]::TryParse($ui.Minutes.Text, [ref]$minutes) -or $minutes -lt 1 -or $minutes -gt 720) {
        $ui.Note.Text = $T.range
        $ui.Minutes.SelectAll()
        [void]$ui.Minutes.Focus()
        return
    }
    Start-Timer $minutes
}
$timer = [Windows.Threading.DispatcherTimer]::new()
$timer.Interval = [TimeSpan]::FromSeconds(1)
$timer.Add_Tick({ Update-Countdown })
$ui.Short.Add_Click({ Start-Timer 15 })
$ui.Medium.Add_Click({ Start-Timer 30 })
$ui.Long.Add_Click({ Start-Timer 60 })
$ui.Start.Add_Click({ Start-Custom })
$ui.Minutes.Add_GotKeyboardFocus({ $ui.Minutes.SelectAll() })
$ui.Minutes.Add_KeyDown({
    param($sender, $eventArgs)
    if ($eventArgs.Key -eq 'Return') {
        $eventArgs.Handled = $true
        Start-Custom
    }
})
$ui.Cancel.Add_Click({ Stop-Timer })
$ui.Toggle.Add_Click({ if ($script:isOn) { Set-Off } else { Set-On } })

function Set-FullScreen([bool]$full) {
    if ($full) {
        $window.ResizeMode = 'CanMinimize'
        $window.WindowState = 'Maximized'
    } else {
        $window.WindowState = 'Normal'
        $window.ResizeMode = 'CanResizeWithGrip'
    }
}
$ui.Quit.Add_Click({ $window.Close() })
$ui.Minimize.Add_Click({ $window.WindowState = 'Minimized' })
$ui.Expand.Add_Click({ Set-FullScreen ($window.WindowState -ne 'Maximized') })
$ui.Help.Add_Click({ [Windows.MessageBox]::Show($window, $T.about, 'OpenSleep') | Out-Null })
$ui.TitleBar.Add_MouseLeftButtonDown({
    param($sender, $eventArgs)
    if ($eventArgs.ClickCount -eq 2) {
        Set-FullScreen ($window.WindowState -ne 'Maximized')
    } elseif ($window.WindowState -eq 'Normal') {
        $window.DragMove()
    }
})
$window.Add_PreviewKeyDown({
    param($sender, $eventArgs)
    if ($eventArgs.Key -eq 'F11') {
        Set-FullScreen ($window.WindowState -ne 'Maximized')
        $eventArgs.Handled = $true
    } elseif ($eventArgs.Key -eq 'Escape' -and $window.WindowState -eq 'Maximized') {
        Set-FullScreen $false
        $eventArgs.Handled = $true
    }
})
$window.Add_Closing({
    param($sender, $eventArgs)
    if ($script:isOn) { Set-Off }
    $eventArgs.Cancel = $script:isOn
})
try {
    Update-Ui
    $window.Width = [math]::Min(800, [Windows.SystemParameters]::WorkArea.Width)
    $window.Height = [math]::Min(780, [Windows.SystemParameters]::WorkArea.Height)
    Set-FullScreen $true
    [void]$window.ShowDialog()
} finally {
    try {
        if ($script:previous) { Restore-Lid }
    } finally {
        $instance.ReleaseMutex()
        $instance.Dispose()
    }
}
