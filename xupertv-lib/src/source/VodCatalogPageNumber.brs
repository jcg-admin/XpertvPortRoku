' Contrato positivo Integer32 para páginas, columnas y generaciones.
function IsVodCatalogIntegerType(kind as String) as Boolean
    kind = LCase(kind)
    return kind = "integer" or kind = "roint" or kind = "rointeger"
end function

function NonnegativeVodCatalogInteger(value as Dynamic) as Integer
    if not IsVodCatalogIntegerType(Type(value)) then return -1
    ' Roku puede materializar un Integer como roInteger al guardarlo en un AA.
    ' No comparar el objeto encapsulado ni admitir otras representaciones.
    numeric# = value
    if not (numeric# >= 0# and numeric# < 2147483648#) then return -1
    canonical% = numeric#
    if numeric# <> canonical% then return -1
    return canonical%
end function

function PositiveVodCatalogInteger(value as Dynamic) as Integer
    canonical% = NonnegativeVodCatalogInteger(value)
    if canonical% < 1 then return 0
    return canonical%
end function
