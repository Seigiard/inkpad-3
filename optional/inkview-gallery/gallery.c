#include <inkview.h>
#include <stdlib.h>
#include <unistd.h>

static ifont *heading, *label, *detail;
static int pressed = -1, progress, hourglass, panel;
static iconfig *settings;
static char temporary[] = "/tmp/inkview-gallery-XXXXXX";
static char input[256] = "Пример";

static imenu basic[] = {
    {ITEM_HEADER, 0, "Приложения", NULL},
    {ITEM_ACTIVE, 1, "Читалка", NULL},
    {ITEM_ACTIVE, 2, "Словарь", NULL},
    {ITEM_ACTIVE, 3, "Заметки", NULL},
    {0}
};

static imenuex extended[] = {
    {.type=ITEM_HEADER, .text="Приложения"},
    {.type=ITEM_ACTIVE, .index=1, .text="Читалка"},
    {.type=ITEM_ACTIVE, .index=2, .text="Словарь"},
    {.type=ITEM_SEPARATOR, .text=""},
    {.type=ITEM_INACTIVE, .index=3, .text="Заметки"},
    {.type=ITEM_BULLET, .index=4, .text="Избранное"},
    {0}
};

static char *modes[] = {"Светлая", "Тёмная", "По расписанию", NULL};
static iconfigedit fields[] = {
    {.type=CFG_CHECKBOX, .text="Показывать часы", .name="clock", .deflt="1"},
    {.type=CFG_INDEX, .text="Тема", .name="theme", .deflt="0", .variants=modes},
    {.type=CFG_TEXT, .text="Название", .name="title", .deflt="Библиотека"},
    {0}
};

static void text(int x, int y, int w, int h, ifont *font, const char *s, int align) {
    SetFont(font, BLACK);
    DrawTextRect(x, y, w, h, s, align | VALIGN_MIDDLE | DOTS);
}

static const struct { const char *name, *api; } samples[] = {
    {"Обычное меню", "OpenMenu"},
    {"Меню с иконками", "OpenMenuEx"},
    {"Две кнопки", "Dialog"},
    {"Три кнопки", "Dialog3"},
    {"Длинный список", "OpenList · 36 примеров"},
    {"Настройки", "OpenConfigEditor · демо"},
    {"Ход операции", "OpenProgressbar"},
    {"Песочные часы", "ShowHourglassForce"},
    {"Сообщение", "Message"},
    {"Клавиатура", "OpenKeyboard"},
    {"Системная панель", "SetPanelType"},
    {"Шторка и подсветка", "OpenControlPanel"},
};
enum { count = sizeof samples / sizeof samples[0], exit_id = count };
static int row_height(void) { return (ScreenHeight() - 380) / (count / 2); }

static void draw(void) {
    int w = ScreenWidth(), h = row_height();
    ClearScreen();
    text(60, 25, w-400, 130, heading, "InkView Gallery", ALIGN_LEFT);
    text(w-330, 25, 270, 130, label, "Выйти", ALIGN_RIGHT);
    for (int i = 0; i < count; ++i) {
        int x = (i%2) * w/2 + 60, y = 180 + i/2*h;
        if (!(i%2)) FillArea(60, y, w-120, 3, BLACK);
        text(x, y+h/2-70, w/2-100, 72, label, samples[i].name, ALIGN_LEFT);
        text(x, y+h/2+4, w/2-100, 60, detail, samples[i].api, ALIGN_LEFT);
    }
    FillArea(w/2, 180, 2, h*(count/2), LGRAY);
    int bottom = 180 + h*(count/2);
    FillArea(60, bottom, w-120, 3, BLACK);
    text(60, bottom+14, w-120, 74, detail, "В шторке меняются реальные настройки.", ALIGN_LEFT);
    text(60, bottom+84, w-120, 70, detail, panel ? "Коснитесь «Системная панель», чтобы скрыть её." :
         "Остальные примеры используют тестовые данные.", ALIGN_LEFT);
    FullUpdate();
}

static int hit(int x, int y) {
    if (y < 180) return x >= ScreenWidth()-330 ? exit_id : -1;
    int index = (y-180)/row_height()*2 + (x >= ScreenWidth()/2);
    return index < count ? index : -1;
}

static void selected(int id) {
    if (id > 0) Message(ICON_INFORMATION, "Пример", "Пункт выбран", 1200);
}
static void answered(int id) { (void)id; }
static void edited(char *value) { (void)value; }
static iv_handler before_editor;

static void config_closed(void) {
    if (!before_editor) return;
    iv_handler previous = before_editor;
    before_editor = NULL;
    pressed = -1;
    if (GetEventHandler() != previous) SetEventHandler(previous);
    else draw();
}
static void changed(char *name) { (void)name; }

static iv_handler before_list;
static int separator;
enum { demo_rows = 36 };

static void leave_list(void) {
    if (!before_list) return;
    iv_handler previous = before_list;
    before_list = NULL;
    pressed = -1;
    SetPanelSeparatorEnabled(separator);
    SetEventHandler(previous);
}

static int list_event(int action, int x, int y, int idx, int state) {
    (void)state;
    // LIST_EXIT belongs to the whole list and has no usable row index.
    if (action == LIST_EXIT) {
        leave_list();
        return 0;
    }
    if (!before_list || idx < 0 || idx >= demo_rows + 2) return 0;
    int back = idx == 0 || idx == demo_rows + 1;
    char title[80];
    if (back) snprintf(title, sizeof title, "Назад в галерею");
    else snprintf(title, sizeof title, "Приложение %02d", idx);
    if (action == LIST_PAINT) {
        text(x+36, y, ScreenWidth()-100, 132, label, title, ALIGN_LEFT);
    } else if (action == LIST_OPEN) {
        if (back) leave_list();
        else Message(ICON_INFORMATION, "Выбрано", title, 1200);
    }
    return 0;
}

static void advance(void) {
    if (!progress) return;
    if (progress == 100) {
        progress = 0;
        CloseProgressbar();
        return;
    }
    progress += 20;
    UpdateProgressbar("Проверяем книги…", progress);
    SetHardTimer("gallery-progress", advance, 850);
}
static void stop_progress(int id) {
    (void)id;
    progress = 0;
    ClearTimer(advance);
}
static void finish_hourglass(void) {
    hourglass = 0;
    HideHourglass();
}

static void open_sample(int id) {
    irect r;
    switch (id) {
    case 0:
        r = GetMenuRect(basic);
        OpenMenu(basic, 0, (ScreenWidth()-r.w)/2, (ScreenHeight()-r.h)/2, selected);
        break;
    case 1:
        r = GetMenuRectEx(extended);
        OpenMenuEx(extended, 0, (ScreenWidth()-r.w)/2, (ScreenHeight()-r.h)/2, selected);
        break;
    case 2:
        Dialog(ICON_QUESTION, "Перезагрузить устройство?", "Это пример. Перезагрузки не будет.",
               "Отмена", "Перезагрузить", answered);
        break;
    case 3:
        Dialog3(ICON_QUESTION, "Как открыть книгу?", "Это пример. Книга не откроется.",
                "Сначала", "Продолжить", "Отмена", answered);
        break;
    case 4:
        before_list = GetEventHandler();
        separator = IsPanelSeparatorEnabled();
        OpenList("Приложения", NULL, ScreenWidth(), 132, demo_rows + 2, 0, list_event);
        break;
    case 5:
        if (settings) {
            before_editor = GetEventHandler();
            OpenConfigEditor("Пример настроек", settings, fields, config_closed, changed);
        } else Message(ICON_WARNING, "Настройки", "Временные настройки недоступны", 2500);
        break;
    case 6:
        progress = 20;
        OpenProgressbar(ICON_INFORMATION, "Пример", "Проверяем книги…", progress, stop_progress);
        if (progress) SetHardTimer("gallery-progress", advance, 850);
        break;
    case 7:
        hourglass = 1;
        ShowHourglassForce();
        SetHardTimer("gallery-hourglass", finish_hourglass, 2200);
        break;
    case 8:
        Message(ICON_INFORMATION, "Пример", "Синхронизация завершена", 2500);
        break;
    case 9:
        OpenKeyboard("Пример поиска", input, 48, KBD_NORMAL, edited);
        break;
    case 10:
        panel = !panel;
        SetPanelType(panel ? PANEL_ENABLED : PANEL_DISABLED);
        draw();
        break;
    case 11: {
        control_panel ctx = {0};
        OpenControlPanel(&ctx);
        if (FindTaskByAppName(CONTROL_PANEL_APP_PATH) < 1)
            Message(ICON_WARNING, "Подсветка", "Не удалось открыть системную шторку", 3000);
        break;
    }
    case exit_id:
        CloseApp();
        break;
    }
}

static int event(int type, int x, int y) {
    switch (type) {
    case EVT_INIT: {
        OpenScreen();
        SetPanelType(PANEL_DISABLED);
        heading = OpenFont(DEFAULTFONTB, 72, 1);
        label = OpenFont(DEFAULTFONTB, 48, 1);
        detail = OpenFont(DEFAULTFONT, 39, 1);
        if (!heading || !label || !detail) { CloseApp(); break; }
        ClearScreen();
        SetFont(label, BLACK);
        DrawSymbol(12, 12, SYMBOL_OK);
        extended[1].icon = BitmapFromScreen(0, 0, 72, 72);
        extended[1].font = label;
        int fd = mkstemp(temporary);
        if (fd >= 0) {
            close(fd);
            settings = OpenConfig(temporary, fields);
            if (!settings) unlink(temporary);
        }
        break;
    }
    case EVT_ACTIVATE:
        if (before_editor && GetEventHandler() == before_editor) config_closed();
        break;
    case EVT_SHOW: case EVT_REPAINT: case EVT_ORIENTATION:
        pressed = -1;
        if (heading && label && detail) draw();
        break;
    case EVT_POINTERDOWN:
        pressed = (progress || hourglass) ? -1 : hit(x,y);
        break;
    case EVT_POINTERUP: {
        int id = pressed;
        pressed = -1;
        if (id >= 0 && id == hit(x,y)) open_sample(id);
        break;
    }
    case EVT_POINTERCANCEL: case EVT_HIDE: case EVT_BACKGROUND:
        pressed = -1;
        break;
    case EVT_KEYPRESS:
        if (x == IV_KEY_BACK) CloseApp();
        break;
    case EVT_USBSTORE_IN:
        CloseApp();
        break;
    case EVT_EXIT:
        ClearTimer(advance);
        ClearTimer(finish_hourglass);
        if (hourglass) HideHourglass();
        if (settings) { CloseConfig(settings); unlink(temporary); }
        if (heading) CloseFont(heading);
        if (label) CloseFont(label);
        if (detail) CloseFont(detail);
        free(extended[1].icon);
        break;
    }
    return 0;
}

int main(void) {
    InkViewMain(event);
    return 0;
}
