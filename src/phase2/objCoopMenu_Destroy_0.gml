if (edit_field != -1)
{
    scrCoopCommitEditField();
}
if (did_lock_diable)
{
    global.Diable = true;
    global.coop_suppress_pause = 3;
}
if (instance_number(objTitleScreen))
{
    if (!instance_number(objMenuWindow))
    {
        instance_create(x, y, objMenuWindow);
    }
    if (instance_number(objIntroLogo2))
    {
        objIntroLogo2.Open = true;
    }
}
