if (variable_instance_exists(id, "surf_dirt"))
{
    if (surf_dirt != -1 && surface_exists(surf_dirt))
    {
        surface_free(surf_dirt);
        surf_dirt = -1;
    }
}
