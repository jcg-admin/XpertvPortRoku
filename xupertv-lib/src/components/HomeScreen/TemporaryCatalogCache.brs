function ClearTemporaryCatalogCache(scope as Dynamic) as String
    if not IsWatchScope(scope) or scope <> CurrentWatchScope() then return "unavailable"
    ' El acceso a Ajustes ya suspende la paginación y búsqueda. Si sigue
    ' existiendo otro dueño, no cortar la vista ni permitir que repueble
    ' inmediatamente las entradas que el usuario acaba de eliminar.
    if m.catTask <> invalid or m.itemTask <> invalid or m.vodPageRequestOwner <> invalid or m.vodPageRetirementPending <> invalid or m.searchTask <> invalid or m.vodDetailRequestOwner <> invalid or m.vodDetailRetirementPending <> invalid then return "busy"
    m.catCache = {}
    m.itemCache = {}
    m.liveCatalogCacheStamps = invalid
    m.catCacheOrder = []
    m.itemCacheOrder = []
    m.vodPageCache = invalid
    m.vodPageCacheOrder = []
    m.vodCacheActiveKey = invalid
    m.vodCacheFocusRestoring = false
    m.vodMetadataCache = invalid
    m.vodMetadataScope = invalid
    m.searchSnapshot = invalid
    ' No se modifica la vista actual, persistencia, reproductor, imagen
    ' nativa, preferencias, historial, favoritos ni sesión del proveedor.
    return "cleared"
end function
