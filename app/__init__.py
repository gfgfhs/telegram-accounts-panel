import os

# Кастомные стили (background/contentItem) работают только в неродных стилях Qt Quick Controls.
# На Windows по умолчанию выбирается нативный стиль, который игнорирует кастомизацию,
# поэтому принудительно используем Basic. Переменная читается при создании QML-движка,
# а этот модуль импортируется раньше (через app.core.paths).
os.environ.setdefault("QT_QUICK_CONTROLS_STYLE", "Basic")
