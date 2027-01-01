const std = @import("std");

pub const Language = enum { en, pt_br, pt_pt, es };

// DINX's first-run choice takes priority over the system locale. The shared
// launcher exports it as DINX_APP_LANGUAGE; LANGUAGE is a gettext fallback.
pub fn selected(get: anytype) Language {
    inline for (.{ "DINX_APP_LANGUAGE", "LANGUAGE", "LC_ALL", "LANG" }) |key| {
        if (get(key)) |tag| {
            if (tag.len > 0) return language(tag);
        }
    }
    return .en;
}

pub fn language(tag: []const u8) Language {
    const first = tag[0 .. (std.mem.indexOfScalar(u8, tag, ':') orelse tag.len)];
    if (matches(first, "pt_BR") or matches(first, "pt-BR")) return .pt_br;
    if (matches(first, "pt_PT") or matches(first, "pt-PT")) return .pt_pt;
    if (matches(first, "es")) return .es;
    return .en;
}

fn matches(tag: []const u8, prefix: []const u8) bool {
    return std.mem.eql(u8, tag, prefix) or
        (std.mem.startsWith(u8, tag, prefix) and tag.len > prefix.len and
            (tag[prefix.len] == '.' or tag[prefix.len] == '@' or tag[prefix.len] == '_' or tag[prefix.len] == '-'));
}

const Entry = struct {
    en: []const u8,
    pt_br: []const u8,
    pt_pt: []const u8,
    es: []const u8,
};

// Only UI messages belong in this catalog. Never pass filesystem paths, device
// names, mount options, CSS classes, icon names or user-supplied values to tr.
const catalog = [_]Entry{
    .{ .en = "Pori", .pt_br = "Pori", .pt_pt = "Pori", .es = "Pori" },
    .{ .en = "Drives", .pt_br = "Unidades", .pt_pt = "Unidades", .es = "Unidades" },
    .{ .en = "Refresh", .pt_br = "Atualizar", .pt_pt = "Atualizar", .es = "Actualizar" },
    .{ .en = "Cancel", .pt_br = "Cancelar", .pt_pt = "Cancelar", .es = "Cancelar" },
    .{ .en = "Save", .pt_br = "Salvar", .pt_pt = "Guardar", .es = "Guardar" },
    .{ .en = "Mount", .pt_br = "Montar", .pt_pt = "Montar", .es = "Montar" },
    .{ .en = "Unmount", .pt_br = "Desmontar", .pt_pt = "Desmontar", .es = "Desmontar" },
    .{ .en = "Edit mount", .pt_br = "Editar montagem", .pt_pt = "Editar montagem", .es = "Editar montaje" },
    .{ .en = "Remove mount", .pt_br = "Remover montagem", .pt_pt = "Remover montagem", .es = "Eliminar montaje" },
    .{ .en = "Format", .pt_br = "Formatar", .pt_pt = "Formatar", .es = "Formatear" },
    .{ .en = "Delete", .pt_br = "Excluir", .pt_pt = "Eliminar", .es = "Eliminar" },
    .{ .en = "Resize", .pt_br = "Redimensionar", .pt_pt = "Redimensionar", .es = "Redimensionar" },
    .{ .en = "Create partition", .pt_br = "Criar partição", .pt_pt = "Criar partição", .es = "Crear partición" },
    .{ .en = "Create partition table", .pt_br = "Criar tabela de partições", .pt_pt = "Criar tabela de partições", .es = "Crear tabla de particiones" },
    .{ .en = "Create table", .pt_br = "Criar tabela", .pt_pt = "Criar tabela", .es = "Crear tabla" },
    .{ .en = "Format whole disk", .pt_br = "Formatar disco inteiro", .pt_pt = "Formatar disco inteiro", .es = "Formatear disco completo" },
    .{ .en = "New partition", .pt_br = "Nova partição", .pt_pt = "Nova partição", .es = "Nueva partición" },
    .{ .en = "Delete partition", .pt_br = "Excluir partição", .pt_pt = "Eliminar partição", .es = "Eliminar partición" },
    .{ .en = "Not mounted", .pt_br = "Não montado", .pt_pt = "Não montado", .es = "Sin montar" },
    .{ .en = "Not mounted (a Pori mount unit exists)", .pt_br = "Não montado (existe um serviço de montagem do Pori)", .pt_pt = "Não montado (existe um serviço de montagem do Pori)", .es = "Sin montar (existe un servicio de montaje de Pori)" },
    .{ .en = "No drives found", .pt_br = "Nenhuma unidade encontrada", .pt_pt = "Nenhuma unidade encontrada", .es = "No se encontraron unidades" },
    .{ .en = "Not connected", .pt_br = "Não conectado", .pt_pt = "Não ligado", .es = "No conectado" },
    .{ .en = "Select a drive to see what Pori can do with it", .pt_br = "Selecione uma unidade para ver o que o Pori pode fazer com ela", .pt_pt = "Selecione uma unidade para ver o que o Pori pode fazer com ela", .es = "Selecciona una unidad para ver qué puede hacer Pori con ella" },
    .{ .en = "Mounted by fstab, not managed by Pori", .pt_br = "Montado pelo fstab; não gerenciado pelo Pori", .pt_pt = "Montado pelo fstab; não gerido pelo Pori", .es = "Montado mediante fstab; Pori no lo administra" },
    .{ .en = "Managed mount", .pt_br = "Montagem gerenciada", .pt_pt = "Montagem gerida", .es = "Montaje administrado" },
    .{ .en = "Layout", .pt_br = "Layout", .pt_pt = "Disposição", .es = "Distribución" },
    .{ .en = "The disk is read-only", .pt_br = "O disco é somente leitura", .pt_pt = "O disco é só de leitura", .es = "El disco es de solo lectura" },
    .{ .en = "No free space left on this disk", .pt_br = "Não há espaço livre neste disco", .pt_pt = "Não há espaço livre neste disco", .es = "No queda espacio libre en este disco" },
    .{ .en = "Unmount the drive first", .pt_br = "Desmonte a unidade primeiro", .pt_pt = "Desmonte a unidade primeiro", .es = "Desmonta la unidad primero" },
    .{ .en = "The drive is read-only", .pt_br = "A unidade é somente leitura", .pt_pt = "A unidade é só de leitura", .es = "La unidad es de solo lectura" },
    .{ .en = "Active", .pt_br = "Ativo", .pt_pt = "Ativo", .es = "Activo" },
    .{ .en = "Inactive", .pt_br = "Inativo", .pt_pt = "Inativo", .es = "Inactivo" },
    .{ .en = "Inactive, drive not connected", .pt_br = "Inativo, unidade não conectada", .pt_pt = "Inativo, unidade não ligada", .es = "Inactivo, unidad no conectada" },
    .{ .en = "Device", .pt_br = "Dispositivo", .pt_pt = "Dispositivo", .es = "Dispositivo" },
    .{ .en = "Type", .pt_br = "Tipo", .pt_pt = "Tipo", .es = "Tipo" },
    .{ .en = "Size", .pt_br = "Tamanho", .pt_pt = "Tamanho", .es = "Tamaño" },
    .{ .en = "Contents", .pt_br = "Conteúdo", .pt_pt = "Conteúdo", .es = "Contenido" },
    .{ .en = "Filesystem", .pt_br = "Sistema de arquivos", .pt_pt = "Sistema de ficheiros", .es = "Sistema de archivos" },
    .{ .en = "Label", .pt_br = "Rótulo", .pt_pt = "Etiqueta", .es = "Etiqueta" },
    .{ .en = "Drive", .pt_br = "Unidade", .pt_pt = "Unidade", .es = "Unidad" },
    .{ .en = "Available", .pt_br = "Disponível", .pt_pt = "Disponível", .es = "Disponible" },
    .{ .en = "Access", .pt_br = "Acesso", .pt_pt = "Acesso", .es = "Acceso" },
    .{ .en = "Read-only", .pt_br = "Somente leitura", .pt_pt = "Só de leitura", .es = "Solo lectura" },
    .{ .en = "Model", .pt_br = "Modelo", .pt_pt = "Modelo", .es = "Modelo" },
    .{ .en = "Vendor", .pt_br = "Fabricante", .pt_pt = "Fabricante", .es = "Fabricante" },
    .{ .en = "Serial", .pt_br = "Número de série", .pt_pt = "Número de série", .es = "Número de serie" },
    .{ .en = "Table", .pt_br = "Tabela", .pt_pt = "Tabela", .es = "Tabla" },
    .{ .en = "Free", .pt_br = "Livre", .pt_pt = "Livre", .es = "Libre" },
    .{ .en = "Description", .pt_br = "Descrição", .pt_pt = "Descrição", .es = "Descripción" },
    .{ .en = "Mount point", .pt_br = "Ponto de montagem", .pt_pt = "Ponto de montagem", .es = "Punto de montaje" },
    .{ .en = "Options", .pt_br = "Opções", .pt_pt = "Opções", .es = "Opciones" },
    .{ .en = "State", .pt_br = "Estado", .pt_pt = "Estado", .es = "Estado" },
    .{ .en = "Mount Disk", .pt_br = "Montar disco", .pt_pt = "Montar disco", .es = "Montar disco" },
    .{ .en = "Edit Mount", .pt_br = "Editar montagem", .pt_pt = "Editar montagem", .es = "Editar montaje" },
    .{ .en = "Description (optional)", .pt_br = "Descrição (opcional)", .pt_pt = "Descrição (opcional)", .es = "Descripción (opcional)" },
    .{ .en = "Recommended mount options", .pt_br = "Opções de montagem recomendadas", .pt_pt = "Opções de montagem recomendadas", .es = "Opciones de montaje recomendadas" },
    .{ .en = "Additional options (optional)", .pt_br = "Opções adicionais (opcional)", .pt_pt = "Opções adicionais (opcional)", .es = "Opciones adicionales (opcional)" },
    .{ .en = "e.g. Games drive, Backup disk", .pt_br = "Ex.: disco de jogos, disco de backup", .pt_pt = "Ex.: disco de jogos, disco de cópias de segurança", .es = "Ej.: disco de juegos, disco de respaldo" },
    .{ .en = "e.g. nofail", .pt_br = "Ex.: nofail", .pt_pt = "Ex.: nofail", .es = "Ej.: nofail" },
    .{ .en = "e.g. Games, Backup", .pt_br = "Ex.: Jogos, Backup", .pt_pt = "Ex.: Jogos, Cópia de segurança", .es = "Ej.: Juegos, Respaldo" },
    .{ .en = "Proceed Anyway", .pt_br = "Continuar mesmo assim", .pt_pt = "Continuar na mesma", .es = "Continuar de todos modos" },
    .{ .en = "Label (optional)", .pt_br = "Rótulo (opcional)", .pt_pt = "Etiqueta (opcional)", .es = "Etiqueta (opcional)" },
    .{ .en = "Partition name (optional)", .pt_br = "Nome da partição (opcional)", .pt_pt = "Nome da partição (opcional)", .es = "Nombre de la partición (opcional)" },
    .{ .en = "Overwrite the whole disk first", .pt_br = "Sobrescrever o disco inteiro primeiro", .pt_pt = "Sobrescrever o disco inteiro primeiro", .es = "Sobrescribir primero el disco completo" },
    .{ .en = "Slow: writes to every sector, and nothing is recoverable afterwards", .pt_br = "Lento: grava em todos os setores; nada poderá ser recuperado depois", .pt_pt = "Lento: escreve em todos os setores; nada poderá ser recuperado depois", .es = "Lento: escribe en todos los sectores; después no se podrá recuperar nada" },
    .{ .en = "Where", .pt_br = "Local", .pt_pt = "Local", .es = "Ubicación" },
    .{ .en = "Drag to the size you want, or type one, e.g. 500M, 20G, 50%", .pt_br = "Arraste até o tamanho desejado ou digite um, ex.: 500M, 20G, 50%", .pt_pt = "Arraste até ao tamanho pretendido ou introduza um, ex.: 500M, 20G, 50%", .es = "Arrastra hasta el tamaño deseado o escribe uno, p. ej., 500M, 20G, 50%" },
    .{ .en = "Size now", .pt_br = "Tamanho atual", .pt_pt = "Tamanho atual", .es = "Tamaño actual" },
    .{ .en = "Can grow to", .pt_br = "Pode crescer até", .pt_pt = "Pode crescer até", .es = "Puede crecer hasta" },
    .{ .en = "no room after it", .pt_br = "sem espaço depois", .pt_pt = "sem espaço depois", .es = "sin espacio después" },
    .{ .en = "New size", .pt_br = "Novo tamanho", .pt_pt = "Novo tamanho", .es = "Nuevo tamaño" },
    .{ .en = "Table type", .pt_br = "Tipo de tabela", .pt_pt = "Tipo de tabela", .es = "Tipo de tabla" },
    .{ .en = "GPT: modern, no size or count limits", .pt_br = "GPT: moderno, sem limites de tamanho ou quantidade", .pt_pt = "GPT: moderno, sem limites de tamanho ou quantidade", .es = "GPT: moderno, sin límites de tamaño ni cantidad" },
    .{ .en = "MBR: for very old hardware and 32-bit systems", .pt_br = "MBR: para hardware muito antigo e sistemas de 32 bits", .pt_pt = "MBR: para hardware muito antigo e sistemas de 32 bits", .es = "MBR: para equipos muy antiguos y sistemas de 32 bits" },
    .{ .en = "Partitions", .pt_br = "Partições", .pt_pt = "Partições", .es = "Particiones" },
    .{ .en = "Put a filesystem on this empty partition", .pt_br = "Criar um sistema de arquivos nesta partição vazia", .pt_pt = "Criar um sistema de ficheiros nesta partição vazia", .es = "Crear un sistema de archivos en esta partición vacía" },
    .{ .en = "Remove this empty partition and leave its space unallocated", .pt_br = "Remover esta partição vazia e deixar o espaço não alocado", .pt_pt = "Remover esta partição vazia e deixar o espaço não atribuído", .es = "Eliminar esta partición vacía y dejar su espacio sin asignar" },
    .{ .en = "Create a dinit mount service for this drive", .pt_br = "Criar um serviço de montagem dinit para esta unidade", .pt_pt = "Criar um serviço de montagem dinit para esta unidade", .es = "Crear un servicio de montaje dinit para esta unidad" },
    .{ .en = "Write a GPT or MBR table so the disk can hold partitions", .pt_br = "Criar uma tabela GPT ou MBR para o disco conter partições", .pt_pt = "Criar uma tabela GPT ou MBR para o disco conter partições", .es = "Escribir una tabla GPT o MBR para que el disco admita particiones" },
    .{ .en = "Put a filesystem directly on the disk, with no partition table", .pt_br = "Criar um sistema de arquivos diretamente no disco, sem tabela de partições", .pt_pt = "Criar um sistema de ficheiros diretamente no disco, sem tabela de partições", .es = "Crear un sistema de archivos directamente en el disco, sin tabla de particiones" },
    .{ .en = "Replace the filesystem on this drive. This destroys its contents.", .pt_br = "Substituir o sistema de arquivos desta unidade. Isso destrói seu conteúdo.", .pt_pt = "Substituir o sistema de ficheiros desta unidade. Isto destrói o seu conteúdo.", .es = "Sustituir el sistema de archivos de esta unidad. Esto destruye su contenido." },
    .{ .en = "Pori cannot see this partition's disk layout", .pt_br = "O Pori não consegue ver o layout do disco desta partição", .pt_pt = "O Pori não consegue ver a disposição do disco desta partição", .es = "Pori no puede ver la distribución del disco de esta partición" },
    .{ .en = "No room to grow or shrink into", .pt_br = "Sem espaço para crescer ou diminuir", .pt_pt = "Sem espaço para aumentar ou diminuir", .es = "No hay espacio para ampliar o reducir" },
    .{ .en = "Grow or shrink this partition at its end, filesystem included", .pt_br = "Aumentar ou diminuir esta partição no final, incluindo o sistema de arquivos", .pt_pt = "Aumentar ou diminuir esta partição no fim, incluindo o sistema de ficheiros", .es = "Ampliar o reducir esta partición por el final, incluido el sistema de archivos" },
    .{ .en = "Remove this partition from the table and leave its space unallocated", .pt_br = "Remover esta partição da tabela e deixar seu espaço não alocado", .pt_pt = "Remover esta partição da tabela e deixar o seu espaço não atribuído", .es = "Eliminar esta partición de la tabla y dejar su espacio sin asignar" },
};

pub fn tr(locale: Language, text: []const u8) []const u8 {
    if (locale == .en) return text;
    for (&catalog) |*entry| {
        if (std.mem.eql(u8, text, entry.en)) return switch (locale) {
            .pt_br => entry.pt_br,
            .pt_pt => entry.pt_pt,
            .es => entry.es,
            .en => unreachable,
        };
    }
    return text;
}

test "launcher language overrides the system locale" {
    const chosen = struct {
        fn get(key: []const u8) ?[]const u8 {
            if (std.mem.eql(u8, key, "DINX_APP_LANGUAGE")) return "pt-BR";
            if (std.mem.eql(u8, key, "LANGUAGE")) return "es_ES:en";
            return null;
        }
    };
    const inherited = struct {
        fn get(key: []const u8) ?[]const u8 {
            if (std.mem.eql(u8, key, "DINX_APP_LANGUAGE")) return "";
            if (std.mem.eql(u8, key, "LANGUAGE")) return "pt_PT:pt:en";
            return null;
        }
    };
    const absent = struct {
        fn get(_: []const u8) ?[]const u8 {
            return null;
        }
    };
    try std.testing.expectEqualStrings("Salvar", tr(selected(chosen.get), "Save"));
    try std.testing.expectEqualStrings("Guardar", tr(selected(inherited.get), "Save"));
    try std.testing.expectEqualStrings("Save", tr(selected(absent.get), "Save"));
}

test "selected language translates Pori UI, unknown text falls back unchanged" {
    const cases = .{
        .{ "pt-BR", "Drives", "Unidades", "Save", "Salvar" },
        .{ "pt_PT:pt:en", "Filesystem", "Sistema de ficheiros", "Save", "Guardar" },
        .{ "es_ES.UTF-8", "No drives found", "No se encontraron unidades", "Delete", "Eliminar" },
        .{ "en-US", "Drives", "Drives", "Save", "Save" },
        .{ "fr_FR.UTF-8", "Drives", "Drives", "Save", "Save" },
    };
    inline for (cases) |case| {
        try std.testing.expectEqualStrings(case[2], tr(language(case[0]), case[1]));
        try std.testing.expectEqualStrings(case[4], tr(language(case[0]), case[3]));
    }
    inline for (.{ "nvme0n1", "/mnt/Save", "destructive-action", "view-refresh-symbolic" }) |value| {
        try std.testing.expectEqualStrings(value, tr(.pt_br, value));
    }
}
