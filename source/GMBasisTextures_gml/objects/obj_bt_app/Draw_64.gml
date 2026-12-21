draw_clear(DEMO_BACK);
if (page != undefined)
{
    page.draw();
    demo_text(DEMO_W / 2, 14, page.title, DEMO_TEXT, 30, fa_center);
    if (demo_button(12, 8, 210, 50, "< Back to menu")) open_page("menu");
    exit;
}
demo_text(DEMO_W / 2, 40, "GMBasisTextures", c_white, 64, fa_center);
demo_text(DEMO_W / 2, 140, "Textures that stay compressed on the graphics card: a quarter of the memory", DEMO_SOFT, 26, fa_center);
var _cards = [
    ["sprites", "Sprites", "GameMaker's own page on the left,\na .ktx2 file on the right"],
    ["floor", "A floor in 3D", "vertex_submit, with and\nwithout smaller levels"],
    ["measure", "Size and time", "PNG files beside .ktx2 files:\nloading and memory"],
    ["tests", "Self-test", "Compares pixels, and feeds\ndamaged files"]];
var _go = "";
for (var _i = 0; _i < 4; _i++)
{
    var _x = 70 + (_i mod 2) * 580, _y = 220 + (_i div 2) * 190;
    var _over = demo_mouse_in(_x, _y, 560, 166);
    demo_round(_x, _y, 560, 166, _over ? #2c3a55 : DEMO_PANEL, 24);
    demo_round(_x, _y + 26, 8, 114, demo_color(_i * 2), 6);
    demo_text(_x + 32, _y + 18, _cards[_i][1], c_white, 38);
    demo_text(_x + 32, _y + 76, _cards[_i][2], DEMO_SOFT, 26);
    if (_over && mouse_check_button_pressed(mb_left) && !autotest) _go = _cards[_i][0];
}
demo_text(DEMO_W / 2, 640, $"This device: {basis_format_name(basis_best_format())}{basis_best_format() == BasisFormat.Rgba ? " (not compressed on the graphics card)" : ""}", DEMO_SOFT, 24, fa_center);
if (_go != "") open_page(_go);
