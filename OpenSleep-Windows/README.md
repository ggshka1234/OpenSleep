# OpenSleep для Windows 11

OpenSleep 1.6.1 для Windows 11 x64. Интерфейс на C# и WPF использует язык Windows (русский, английский или испанский). EXE работает самостоятельно, без PowerShell.

[Скачать OpenSleep.exe для Windows 11 x64](https://github.com/ggshka1234/OpenSleep/releases/latest/download/OpenSleep.exe) · [Download for Windows](https://github.com/ggshka1234/OpenSleep/releases/latest/download/OpenSleep.exe)

![Полноэкранный режим OpenSleep на Windows 11](Preview.png)

1. Откройте **OpenSleep.exe**. Если скачали ZIP, распакуйте архив и откройте **OpenSleep.exe**. При обновлении замените старые ярлыки, ведущие на скрипт.
2. Нажмите **Включить**, чтобы ноутбук продолжал работать с закрытой крышкой и при бездействии. Это действует и на батарее.
3. Нажмите **Выключить** или закройте окно, чтобы вернуть предыдущие настройки.

Программа открывается на весь экран. **Esc** возвращает окно. Клавиша **F11**, зелёная кнопка и двойной щелчок по заголовку переключают режим окна. Жёлтая кнопка сворачивает программу, красная закрывает её.

Для быстрого старта таймера выберите **15**, **30** или **60 минут**. Для другого времени введите число минут и нажмите **Enter** или стрелку справа.

Таймер на 1–720 минут включает режим и отправляет компьютер в сон по окончании отсчёта, даже если крышка открыта. Сохраните работу заранее. Кнопка **Отмена** отменяет только отсчёт.

При включении программа запоминает действия крышки для сети и батареи в `%LOCALAPPDATA%\OpenSleep\lid-settings-v1.txt`. После аварийного завершения откройте приложение снова, чтобы оно восстановило настройки. Не кладите работающий ноутбук в сумку из-за риска перегрева.

Для удаления выключите режим, закройте программу и удалите распакованную папку.

## English

Run **OpenSleep.exe** directly on Windows 11 x64. If using the ZIP, extract it first. Replace any old shortcuts to the PowerShell version. Esc leaves full screen and F11 toggles it. Red closes, yellow minimizes and green switches window size.

Turn on to prevent idle and lid sleep on AC and battery. Turn off or close the window to restore your previous lid settings. Choose 15, 30 or 60 minutes or enter 1–720 minutes and press Enter. When the countdown ends, the computer sleeps even with the lid open. Cancel stops only the timer. Keep the laptop ventilated.

## Build

Run `powershell.exe -NoProfile -File .\Build.ps1` in this folder with 64-bit Windows PowerShell 5.1 and .NET Framework 4.8. The build script invokes the C# compiler. `dist\OpenSleep.exe` contains the WPF interface, translations, wallpaper and icon. The application uses Windows power APIs directly and requires no PowerShell at runtime. The original script and batch file are legacy sources.

[Upstream project](https://github.com/Nth-std/OpenSleep) · MIT
