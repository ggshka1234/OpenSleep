# OpenSleep для Windows 11

Версия для Windows 11 x64 на основе OpenSleep от Nth-std. Использует встроенный Windows PowerShell 5.1. Интерфейс выбирается по языку Windows (русский, английский, испанский).

[Скачать OpenSleep.exe для Windows 11 x64](https://github.com/ggshka1234/OpenSleep/releases/latest/download/OpenSleep.exe) · [Download for Windows](https://github.com/ggshka1234/OpenSleep/releases/latest/download/OpenSleep.exe)

![Полноэкранный режим OpenSleep на Windows 11](Preview.png)

1. Откройте **OpenSleep.exe**. Если скачали ZIP, распакуйте архив целиком и запустите **OpenSleep.bat**.
2. Нажмите **Включить**, чтобы ноутбук продолжал работать с закрытой крышкой и при бездействии. Это действует и на батарее.
3. Нажмите **Выключить** или закройте окно, чтобы вернуть предыдущие настройки.

Программа открывается на весь экран. **Esc** возвращает окно. Клавиша **F11**, зелёная кнопка и двойной щелчок по заголовку переключают режим окна. Жёлтая кнопка сворачивает программу, красная закрывает её.

Для быстрого старта таймера выберите **15**, **30** или **60 минут**. Для другого времени введите число минут и нажмите **Enter** или стрелку справа.

Таймер на 1–720 минут включает режим и отправляет компьютер в сон по окончании отсчёта, даже если крышка открыта. Сохраните работу заранее. Кнопка **Отмена** отменяет только отсчёт.

Изменения затрагивают текущую схему питания. Если завершить процесс принудительно, проверьте действие закрытия крышки в панели управления Windows. Не кладите работающий ноутбук в сумку из-за риска перегрева.

Для удаления выключите режим, закройте программу и удалите распакованную папку.

## English

Open **OpenSleep.exe** directly, or extract the entire ZIP and run **OpenSleep.bat** on Windows 11 x64. Press **Esc** for windowed mode or **F11** to toggle full screen. The red button closes the app, yellow minimizes it and green changes the window size.

Turn on to prevent idle and lid sleep on AC and battery. Turn off or close the window to restore your previous lid settings. Choose 15, 30 or 60 minutes or enter 1–720 minutes and press Enter. When the countdown ends, the computer sleeps even with the lid open. Cancel stops only the timer. Keep the laptop ventilated.

## Build

Run `powershell.exe -NoProfile -File .\Build.ps1` from this folder using Windows PowerShell 5.1 x64 with .NET Framework 4.8. The result is `dist\OpenSleep.exe`. The launcher embeds the script, WPF layout, wallpaper and icon.

[Upstream project](https://github.com/Nth-std/OpenSleep) · MIT
