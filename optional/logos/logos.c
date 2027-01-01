#include <inkview.h>
#include <string.h>

static imenu choices[] = {
    {ITEM_HEADER, 0, "Заставки PocketBook", NULL},
    {ITEM_ACTIVE, 1, "Убрать обе обложки", NULL},
    {ITEM_ACTIVE, 2, "Вернуть обложки", NULL},
    {ITEM_ACTIVE, 3, "Отмена", NULL},
    {0, 0, NULL, NULL}
};

static int matches(iconfig *cfg, const char *value) {
    return cfg && !strcmp(ReadString(cfg, "bootlogo", ""), value)
               && !strcmp(ReadString(cfg, "offlogo", ""), value);
}

static void select_logo(int id) {
    if (id != 1 && id != 2) {
        CloseApp();
        return;
    }
    const char *value = id == 1 ? "@logo_none" : "@cover_logo";
    iconfig *cfg = GetGlobalConfig();
    if (!matches(cfg, "@cover_logo") && !matches(cfg, "@logo_none")) {
        Message(ICON_WARNING, "Заставки", "Настройки отличаются. Изменений нет.", 3000);
        CloseApp();
        return;
    }
    WriteString(cfg, "bootlogo", value);
    WriteString(cfg, "offlogo", value);
    SaveConfig(cfg);
    NotifyConfigChanged();
    iconfig *saved = OpenConfig("/mnt/ext1/system/config/global.cfg", NULL);
    int ok = matches(saved, value);
    if (saved && saved != cfg) CloseConfig(saved);
    Message(ok ? ICON_INFORMATION : ICON_WARNING, "Заставки",
            ok ? "Настройки сохранены. Выключите и включите устройство."
               : "Не удалось проверить сохранение настроек.", 3500);
    CloseApp();
}

static int event(int type, int key, int unused) {
    (void)unused;
    if (type == EVT_INIT) OpenScreen();
    if (type == EVT_SHOW) {
        irect r = GetMenuRect(choices);
        OpenMenu(choices, 0, (ScreenWidth() - r.w) / 2, (ScreenHeight() - r.h) / 2, select_logo);
    }
    if ((type == EVT_KEYPRESS && key == IV_KEY_BACK) || type == EVT_USBSTORE_IN) CloseApp();
    return 0;
}

int main(void) {
    InkViewMain(event);
    return 0;
}
