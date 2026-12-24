# OpenSleep для Windows 11

Версия для Windows 11 x64 на основе OpenSleep от Nth-std. Использует встроенный Windows PowerShell 5.1. Интерфейс выбирается по языку Windows (русский, английский, испанский).

1. Распакуйте весь архив в отдельную папку.
2. Запустите **OpenSleep.bat**. При запуске режим выключен.
3. Нажмите **ВКЛЮЧИТЬ**, чтобы ноутбук продолжал работать при закрытии крышки и бездействии. Это действует и на батарее.
4. Чтобы вернуть прежние настройки крышки, нажмите **ВЫКЛЮЧИТЬ** или закройте окно приложения.

Таймер на 1–720 минут включает режим и отправляет компьютер в сон по окончании отсчёта, даже если крышка открыта. Сохраните работу заранее. Кнопка **Отмена** отменяет только отсчёт.

Изменения затрагивают текущую схему питания. Если завершить процесс принудительно, проверьте действие закрытия крышки в панели управления Windows. Не кладите работающий ноутбук в сумку из-за риска перегрева.

Для удаления выключите режим, закройте программу и удалите распакованную папку.

## English

Extract the entire archive and run **OpenSleep.bat** on Windows 11 x64. Turn on the mode to prevent idle and lid sleep on AC and battery. Turn it off or close the window to restore your previous lid settings. The timer suspends the computer even with the lid open. Cancel stops only the countdown. Keep the laptop ventilated. After a forced exit, check the lid settings in Control Panel.

[Upstream project](https://github.com/Nth-std/OpenSleep) · MIT
