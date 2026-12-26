const std = @import("std");
const env = @import("env.zig");

const Language = enum { en, pt, es };
const Entry = struct {
    source: []const u8,
    pt: []const u8,
    es: []const u8,
};

const entries = [_]Entry{
    .{ .source = "Drives", .pt = "Unidades", .es = "Unidades" },
    .{ .source = "Refresh", .pt = "Atualizar", .es = "Actualizar" },
    .{ .source = "Type", .pt = "Tipo", .es = "Tipo" },
    .{ .source = "Label", .pt = "Rótulo", .es = "Etiqueta" },
    .{ .source = "Drive", .pt = "Unidade", .es = "Unidad" },
    .{ .source = "Device", .pt = "Dispositivo", .es = "Dispositivo" },
    .{ .source = "Size", .pt = "Tamanho", .es = "Tamaño" },
    .{ .source = "Available", .pt = "Disponível", .es = "Disponible" },
    .{ .source = "Access", .pt = "Acesso", .es = "Acceso" },
    .{ .source = "Read-only", .pt = "Só de leitura", .es = "Solo lectura" },
    .{ .source = "Managed mount", .pt = "Montagem gerida", .es = "Montaje gestionado" },
    .{ .source = "Model", .pt = "Modelo", .es = "Modelo" },
    .{ .source = "Vendor", .pt = "Fabricante", .es = "Fabricante" },
    .{ .source = "Serial", .pt = "Número de série", .es = "Número de serie" },
    .{ .source = "Table", .pt = "Tabela", .es = "Tabla" },
    .{ .source = "Contents", .pt = "Conteúdo", .es = "Contenido" },
    .{ .source = "Layout", .pt = "Disposição", .es = "Distribución" },
    .{ .source = "Free", .pt = "Livre", .es = "Libre" },
    .{ .source = "Mount", .pt = "Montar", .es = "Montar" },
    .{ .source = "Save", .pt = "Guardar", .es = "Guardar" },
    .{ .source = "Delete", .pt = "Eliminar", .es = "Eliminar" },
    .{ .source = "Edit mount", .pt = "Editar montagem", .es = "Editar montaje" },
    .{ .source = "Remove mount", .pt = "Remover montagem", .es = "Eliminar montaje" },
    .{ .source = "New partition", .pt = "Nova partição", .es = "Nueva partición" },
    .{ .source = "Delete partition", .pt = "Eliminar partição", .es = "Eliminar partición" },
    .{ .source = "Create partition table", .pt = "Criar tabela de partições", .es = "Crear tabla de particiones" },
    .{ .source = "Format whole disk", .pt = "Formatar disco inteiro", .es = "Formatear disco completo" },
    .{ .source = "Description", .pt = "Descrição", .es = "Descripción" },
    .{ .source = "Description (optional)", .pt = "Descrição (opcional)", .es = "Descripción (opcional)" },
    .{ .source = "Mount point", .pt = "Ponto de montagem", .es = "Punto de montaje" },
    .{ .source = "Recommended mount options", .pt = "Opções de montagem recomendadas", .es = "Opciones de montaje recomendadas" },
    .{ .source = "Additional options", .pt = "Opções adicionais", .es = "Opciones adicionales" },
    .{ .source = "Options", .pt = "Opções", .es = "Opciones" },
    .{ .source = "State", .pt = "Estado", .es = "Estado" },
    .{ .source = "Not connected", .pt = "Não ligado", .es = "No conectado" },
    .{ .source = "The disk is read-only", .pt = "O disco é só de leitura", .es = "El disco es de solo lectura" },
    .{ .source = "The drive is read-only", .pt = "A unidade é só de leitura", .es = "La unidad es de solo lectura" },
    .{ .source = "Unmount the drive first", .pt = "Desmonte primeiro a unidade", .es = "Desmonte primero la unidad" },
    .{ .source = "No free space left on this disk", .pt = "Não há espaço livre neste disco", .es = "No queda espacio libre en este disco" },
    .{ .source = "{d} disk(s) · {d} filesystem(s)", .pt = "{d} disco(s) · {d} sistema(s) de ficheiros", .es = "{d} disco(s) · {d} sistema(s) de archivos" },
    .{ .source = "{d} disk(s) · {d} filesystem(s) · {d} not connected", .pt = "{d} disco(s) · {d} sistema(s) de ficheiros · {d} não ligado(s)", .es = "{d} disco(s) · {d} sistema(s) de archivos · {d} no conectado(s)" },
    .{ .source = "Create a partition in one of {d} gap(s); the largest is {s}", .pt = "Criar uma partição num dos {d} espaços; o maior é {s}", .es = "Crear una partición en uno de {d} espacios; el mayor es {s}" },
    .{ .source = "Active", .pt = "Ativo", .es = "Activo" },
    .{ .source = "Active, mounted at {s}", .pt = "Ativo, montado em {s}", .es = "Activo, montado en {s}" },
    .{ .source = "Cancel", .pt = "Cancelar", .es = "Cancelar" },
    .{ .source = "Create a partition table on {s}", .pt = "Criar uma tabela de partições em {s}", .es = "Crear una tabla de particiones en {s}" },
    .{ .source = "Create a systemd mount unit for this drive", .pt = "Criar uma unidade de montagem para esta unidade", .es = "Crear una unidad de montaje para esta unidad" },
    .{ .source = "Create partition", .pt = "Criar partição", .es = "Crear partición" },
    .{ .source = "Create table", .pt = "Criar tabela", .es = "Crear tabla" },
    .{ .source = "Created a partition on {s} as {s}", .pt = "Partição criada em {s} como {s}", .es = "Partición creada en {s} como {s}" },
    .{ .source = "Created a {s} table on {s}", .pt = "Tabela {s} criada em {s}", .es = "Tabla {s} creada en {s}" },
    .{ .source = "Deleted partition {s}", .pt = "Partição {s} excluída", .es = "Partición {s} eliminada" },
    .{ .source = "Drag to the size you want, or type one, e.g. 500M, 20G, 50%", .pt = "Arraste até ao tamanho desejado ou escreva um, por exemplo 500M, 20G, 50%", .es = "Arrastre hasta el tamaño deseado o escriba uno, por ejemplo 500M, 20G, 50%" },
    .{ .source = "Edit {s}", .pt = "Editar {s}", .es = "Editar {s}" },
    .{ .source = "Enter a size like 500M or 20G, up to {s}", .pt = "Introduza um tamanho como 500M ou 20G, até {s}", .es = "Introduzca un tamaño como 500M o 20G, hasta {s}" },
    .{ .source = "Format", .pt = "Formatar", .es = "Formatear" },
    .{ .source = "Format {s}", .pt = "Formatar {s}", .es = "Formatear {s}" },
    .{ .source = "Formatted {s} as {s}", .pt = "{s} formatado como {s}", .es = "{s} formateado como {s}" },
    .{ .source = "GPT: modern, no size or count limits", .pt = "GPT: moderno, sem limites de tamanho ou quantidade", .es = "GPT: moderno, sin límites de tamaño ni cantidad" },
    .{ .source = "Grow or shrink this partition at its end, filesystem included", .pt = "Aumentar ou reduzir esta partição no fim, incluindo o sistema de ficheiros", .es = "Aumentar o reducir esta partición al final, incluido el sistema de archivos" },
    .{ .source = "Inactive", .pt = "Inativo", .es = "Inactivo" },
    .{ .source = "Inactive, drive not connected", .pt = "Inativo, unidade não ligada", .es = "Inactivo, unidad no conectada" },
    .{ .source = "MBR: for very old hardware and 32-bit systems", .pt = "MBR: para hardware muito antigo e sistemas de 32 bits", .es = "MBR: para hardware muy antiguo y sistemas de 32 bits" },
    .{ .source = "Mount {s}", .pt = "Montar {s}", .es = "Montar {s}" },
    .{ .source = "Mounted at {s}", .pt = "Montado em {s}", .es = "Montado en {s}" },
    .{ .source = "Mounted by fstab, not managed by Pori", .pt = "Montado pelo fstab, não gerido pelo Pori", .es = "Montado por fstab, no gestionado por Pori" },
    .{ .source = "Mounted {s} at {s}", .pt = "{s} montado em {s}", .es = "{s} montado en {s}" },
    .{ .source = "New partition on {s}", .pt = "Nova partição em {s}", .es = "Nueva partición en {s}" },
    .{ .source = "No drives found", .pt = "Nenhuma unidade encontrada", .es = "No se encontraron unidades" },
    .{ .source = "No room to grow or shrink into", .pt = "Não há espaço para aumentar ou reduzir", .es = "No hay espacio para aumentar o reducir" },
    .{ .source = "Not mounted", .pt = "Não montado", .es = "No montado" },
    .{ .source = "Not mounted (a Pori mount unit exists)", .pt = "Não montado (existe uma unidade de montagem Pori)", .es = "No montado (existe una unidad de montaje de Pori)" },
    .{ .source = "Overwrite the whole disk first", .pt = "Substituir primeiro o disco inteiro", .es = "Sobrescribir primero todo el disco" },
    .{ .source = "Partition table on {s}", .pt = "Tabela de partições em {s}", .es = "Tabla de particiones en {s}" },
    .{ .source = "Pori cannot see this partition's disk layout", .pt = "O Pori não consegue ver o esquema de discos desta partição", .es = "Pori no puede ver el diseño de disco de esta partición" },
    .{ .source = "Put a filesystem directly on the disk, with no partition table", .pt = "Colocar um sistema de ficheiros diretamente no disco, sem tabela de partições", .es = "Poner un sistema de archivos directamente en el disco, sin tabla de particiones" },
    .{ .source = "Put a filesystem on this empty partition", .pt = "Colocar um sistema de ficheiros nesta partição vazia", .es = "Poner un sistema de archivos en esta partición vacía" },
    .{ .source = "Remove this empty partition and leave its space unallocated", .pt = "Remover esta partição vazia e deixar o espaço não alocado", .es = "Eliminar esta partición vacía y dejar su espacio sin asignar" },
    .{ .source = "Remove this partition from the table and leave its space unallocated", .pt = "Remover esta partição da tabela e deixar o espaço não alocado", .es = "Eliminar esta partición de la tabla y dejar su espacio sin asignar" },
    .{ .source = "Removed {s}", .pt = "{s} removido", .es = "{s} eliminado" },
    .{ .source = "Replace the filesystem on this drive. This destroys its contents.", .pt = "Substituir o sistema de ficheiros nesta unidade. Isto destrói o seu conteúdo.", .es = "Reemplazar el sistema de archivos de esta unidad. Esto destruye su contenido." },
    .{ .source = "Resize", .pt = "Redimensionar", .es = "Redimensionar" },
    .{ .source = "Resize {s}", .pt = "Redimensionar {s}", .es = "Redimensionar {s}" },
    .{ .source = "Resized {s} to {s}", .pt = "{s} redimensionado para {s}", .es = "{s} redimensionado a {s}" },
    .{ .source = "Saved {s}", .pt = "{s} guardado", .es = "{s} guardado" },
    .{ .source = "Select a drive to see what Pori can do with it", .pt = "Selecione uma unidade para ver o que o Pori pode fazer com ela", .es = "Seleccione una unidad para ver qué puede hacer Pori con ella" },
    .{ .source = "Slow: writes to every sector, and nothing is recoverable afterwards", .pt = "Lento: escreve em todos os sectores e nada poderá ser recuperado depois", .es = "Lento: escribe en todos los sectores y nada se podrá recuperar después" },
    .{ .source = "There is no free space after this partition, so it can only be made smaller. ", .pt = "Não há espaço livre depois desta partição, por isso só pode ser reduzida. ", .es = "No hay espacio libre después de esta partición, por lo que solo puede hacerse más pequeña. " },
    .{ .source = "Type {s} exactly. Nothing happens until you do.", .pt = "Escreva {s} exatamente. Nada acontece até o fazer.", .es = "Escriba {s} exactamente. No ocurrirá nada hasta hacerlo." },
    .{ .source = "Type {s} to confirm", .pt = "Escreva {s} para confirmar", .es = "Escriba {s} para confirmar" },
    .{ .source = "Write a GPT or MBR table so the disk can hold partitions", .pt = "Escrever uma tabela GPT ou MBR para que o disco possa conter partições", .es = "Escribir una tabla GPT o MBR para que el disco pueda contener particiones" },
    .{ .source = "low", .pt = "baixo", .es = "bajo" },
    .{ .source = "high", .pt = "alto", .es = "alto" },
    .{ .source = "full", .pt = "cheio", .es = "lleno" },
};

fn language() Language {
    const keys = [_][]const u8{ "DINX_APP_LANGUAGE", "DINX_FIRST_RUN_LANGUAGE", "LANGUAGE", "LC_ALL", "LC_MESSAGES", "LANG" };
    for (keys) |key| {
        if (env.get(key)) |value| {
            const end = std.mem.indexOfScalar(u8, value, ':') orelse value.len;
            const tag = value[0..end];
            if (tag.len == 0) continue;
            const boundary = tag.len == 2 or (tag.len > 2 and (tag[2] == '-' or tag[2] == '_' or tag[2] == '.' or tag[2] == '@'));
            if (boundary and std.ascii.eqlIgnoreCase(tag[0..2], "pt")) return .pt;
            if (boundary and std.ascii.eqlIgnoreCase(tag[0..2], "es")) return .es;
            return .en;
        }
    }
    return .en;
}

const Placeholder = struct {
    open: usize,
    close: usize,
};

fn nextPlaceholder(text: []const u8, start: usize) ?Placeholder {
    const open = std.mem.indexOfScalarPos(u8, text, start, '{') orelse return null;
    const close = std.mem.indexOfScalarPos(u8, text, open + 1, '}') orelse return null;
    return .{ .open = open, .close = close };
}

fn appendText(out: []u8, out_len: *usize, text: []const u8) bool {
    if (text.len > out.len - out_len.*) return false;
    std.mem.copyForwards(u8, out[out_len.* ..][0..text.len], text);
    out_len.* += text.len;
    return true;
}

pub fn translateFormatted(alloc: std.mem.Allocator, comptime source: []const u8, formatted: []const u8) ![]const u8 {
    const lang = language();
    if (lang == .en) return formatted;

    var target: ?[]const u8 = null;
    for (entries) |entry| {
        if (std.mem.eql(u8, source, entry.source)) {
            target = if (lang == .pt) entry.pt else entry.es;
            break;
        }
    }
    const translated = target orelse return formatted;
    if (std.mem.eql(u8, source, translated)) return formatted;

    const first = nextPlaceholder(source, 0) orelse return alloc.dupe(u8, translated);
    const capacity = std.math.add(usize, formatted.len, translated.len) catch return error.OutOfMemory;
    const out = try alloc.alloc(u8, capacity);
    var out_len: usize = 0;
    var source_pos: usize = 0;
    var formatted_pos: usize = 0;
    var target_pos: usize = 0;
    var placeholder = first;

    while (true) {
        const source_static = source[source_pos..placeholder.open];
        if (!std.mem.startsWith(u8, formatted[formatted_pos..], source_static)) {
            alloc.free(out);
            return formatted;
        }
        formatted_pos += source_static.len;

        const next_source = nextPlaceholder(source, placeholder.close + 1);
        const delimiter = if (next_source) |next| source[placeholder.close + 1 .. next.open] else source[placeholder.close + 1 ..];
        const dynamic_end = if (delimiter.len == 0)
            formatted.len
        else
            std.mem.indexOfPos(u8, formatted, formatted_pos, delimiter) orelse {
                alloc.free(out);
                return formatted;
            };
        const target_placeholder = nextPlaceholder(translated, target_pos) orelse {
            alloc.free(out);
            return formatted;
        };
        if (!appendText(out, &out_len, translated[target_pos..target_placeholder.open]) or
            !appendText(out, &out_len, formatted[formatted_pos..dynamic_end]))
        {
            alloc.free(out);
            return formatted;
        }
        target_pos = target_placeholder.close + 1;
        formatted_pos = dynamic_end;
        source_pos = placeholder.close + 1;

        if (next_source) |next| {
            placeholder = next;
        } else {
            if (!std.mem.eql(u8, formatted[formatted_pos..], source[source_pos..])) {
                alloc.free(out);
                return formatted;
            }
            if (!appendText(out, &out_len, translated[target_pos..])) {
                alloc.free(out);
                return formatted;
            }
            return alloc.realloc(out, out_len) catch {
                alloc.free(out);
                return error.OutOfMemory;
            };
        }
    }
}

pub fn translate(source: []const u8) []const u8 {
    const lang = language();
    if (lang == .en) return source;
    for (entries) |entry| {
        if (std.mem.eql(u8, source, entry.source)) {
            return if (lang == .pt) entry.pt else entry.es;
        }
    }
    return source;
}
