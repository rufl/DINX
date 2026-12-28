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
    .{ .en = "⚠ NTFS Compatibility Warning", .pt_br = "⚠ Aviso de compatibilidade com NTFS", .pt_pt = "⚠ Aviso de compatibilidade com NTFS", .es = "⚠ Advertencia de compatibilidad con NTFS" },
    .{ .en = "Linux does not have full native support for NTFS. While mounting is possible you may experience issues.\n\nEspecially if trying to mount an NTFS drive and play games off Steam it is recommended to back up important data and reformat the drive to a format like ext4.", .pt_br = "O Linux não oferece suporte nativo completo a NTFS. Embora seja possível montar a unidade, podem ocorrer problemas.\n\nEspecialmente se você pretende jogar no Steam usando uma unidade NTFS, recomendamos fazer backup dos dados importantes e reformatá-la com um sistema de arquivos como ext4.", .pt_pt = "O Linux não oferece suporte nativo completo a NTFS. Embora seja possível montar a unidade, podem ocorrer problemas.\n\nEspecialmente se pretender jogar no Steam a partir de uma unidade NTFS, recomendamos fazer uma cópia de segurança dos dados importantes e reformatá-la com um sistema de ficheiros como ext4.", .es = "Linux no ofrece compatibilidad nativa completa con NTFS. Aunque se puede montar la unidad, pueden surgir problemas.\n\nEspecialmente si quieres jugar en Steam desde una unidad NTFS, conviene hacer una copia de seguridad de los datos importantes y reformatearla con un sistema de archivos como ext4." },
    .{ .en = "Remove mount unit", .pt_br = "Remover serviço de montagem", .pt_pt = "Remover serviço de montagem", .es = "Eliminar servicio de montaje" },
    .{ .en = "Remove", .pt_br = "Remover", .pt_pt = "Remover", .es = "Eliminar" },
    .{ .en = "Authentication cancelled", .pt_br = "Autenticação cancelada", .pt_pt = "Autenticação cancelada", .es = "Autenticación cancelada" },
    .{ .en = "Edit", .pt_br = "Editar", .pt_pt = "Editar", .es = "Editar" },
    .{ .en = "Use%", .pt_br = "Uso%", .pt_pt = "Uso%", .es = "Uso%" },
    .{ .en = "none", .pt_br = "nenhuma", .pt_pt = "nenhuma", .es = "ninguna" },
    .{ .en = "GPT table", .pt_br = "Tabela GPT", .pt_pt = "Tabela GPT", .es = "Tabla GPT" },
    .{ .en = "MBR table", .pt_br = "Tabela MBR", .pt_pt = "Tabela MBR", .es = "Tabla MBR" },
    .{ .en = "no table", .pt_br = "sem tabela", .pt_pt = "sem tabela", .es = "sin tabla" },
    .{ .en = "No partition table, nothing allocated", .pt_br = "Sem tabela de partições; nada alocado", .pt_pt = "Sem tabela de partições; nada atribuído", .es = "Sin tabla de particiones; nada asignado" },
    .{ .en = "no filesystem", .pt_br = "sem sistema de arquivos", .pt_pt = "sem sistema de ficheiros", .es = "sin sistema de archivos" },
    .{ .en = "unformatted", .pt_br = "não formatado", .pt_pt = "não formatado", .es = "sin formato" },
    .{ .en = "whole disk", .pt_br = "disco inteiro", .pt_pt = "disco inteiro", .es = "disco completo" },
    .{ .en = "Refreshing drives…", .pt_br = "Atualizando unidades…", .pt_pt = "A atualizar unidades…", .es = "Actualizando unidades…" },
    .{ .en = "Unable to allocate drive refresh", .pt_br = "Não foi possível reservar memória para atualizar as unidades", .pt_pt = "Não foi possível reservar memória para atualizar as unidades", .es = "No se pudo reservar memoria para actualizar las unidades" },
    .{ .en = "Unable to start drive refresh", .pt_br = "Não foi possível iniciar a atualização das unidades", .pt_pt = "Não foi possível iniciar a atualização das unidades", .es = "No se pudo iniciar la actualización de las unidades" },
    .{ .en = "Use default mount options", .pt_br = "Usa as opções de montagem padrão", .pt_pt = "Usa as opções de montagem predefinidas", .es = "Usa las opciones de montaje predeterminadas" },
    .{ .en = "Reduces file sizes and increases lifespan of flash-based media", .pt_br = "Reduz o tamanho dos arquivos e aumenta a vida útil da memória flash", .pt_pt = "Reduz o tamanho dos ficheiros e prolonga a vida útil da memória flash", .es = "Reduce el tamaño de los archivos y prolonga la vida útil de la memoria flash" },
    .{ .en = "Improves performance and reduces writes to the drive", .pt_br = "Melhora o desempenho e reduz as gravações na unidade", .pt_pt = "Melhora o desempenho e reduz as escritas na unidade", .es = "Mejora el rendimiento y reduce las escrituras en la unidad" },
    .{ .en = "Keeps data ordered closely on the platter (beneficial for HDDs)", .pt_br = "Mantém os dados próximos no disco (útil para HDDs)", .pt_pt = "Mantém os dados próximos no disco (útil para HDDs)", .es = "Mantiene los datos próximos en el disco (útil para HDD)" },
    .{ .en = "Frees unused blocks on SSDs for better write performance", .pt_br = "Libera blocos não utilizados em SSDs para melhorar a gravação", .pt_pt = "Liberta blocos não utilizados em SSDs para melhorar a escrita", .es = "Libera bloques sin usar en SSD para mejorar la escritura" },
    .{ .en = "Reduces metadata overhead by disabling extended permissions", .pt_br = "Reduz o custo dos metadados desativando as permissões estendidas", .pt_pt = "Reduz o custo dos metadados desativando as permissões alargadas", .es = "Reduce la sobrecarga de metadatos al desactivar permisos extendidos" },
    .{ .en = "Optimizes allocation for low-end SSDs", .pt_br = "Otimiza a alocação para SSDs de entrada", .pt_pt = "Otimiza a atribuição para SSDs de entrada", .es = "Optimiza la asignación para SSD de gama baja" },
    .{ .en = "Security", .pt_br = "Segurança", .pt_pt = "Segurança", .es = "Seguridad" },
    .{ .en = "Shows the mount in the file manager and sidebar", .pt_br = "Mostra a montagem no gerenciador de arquivos e na barra lateral", .pt_pt = "Mostra a montagem no gestor de ficheiros e na barra lateral", .es = "Muestra el montaje en el gestor de archivos y la barra lateral" },
    .{ .en = "Remounts the filesystem as read-only in case of errors", .pt_br = "Remonta o sistema de arquivos como somente leitura em caso de erros", .pt_pt = "Remonta o sistema de ficheiros como só de leitura em caso de erros", .es = "Vuelve a montar el sistema de archivos en modo de solo lectura si hay errores" },
    .{ .en = "Mount with your user permissions", .pt_br = "Monta com as permissões do usuário", .pt_pt = "Monta com as permissões do utilizador", .es = "Monta con los permisos de tu usuario" },
    .{ .en = "Mount with your user group permissions", .pt_br = "Monta com as permissões do grupo do usuário", .pt_pt = "Monta com as permissões do grupo do utilizador", .es = "Monta con los permisos del grupo de tu usuario" },
    .{ .en = "Forces all write operations to be flushed immediately", .pt_br = "Força a gravação imediata de todas as operações de escrita", .pt_pt = "Força a escrita imediata de todas as operações", .es = "Fuerza que todas las escrituras se guarden inmediatamente" },
    .{ .en = "Show otherwise hidden files", .pt_br = "Mostra arquivos que normalmente ficam ocultos", .pt_pt = "Mostra ficheiros que normalmente ficam ocultos", .es = "Muestra archivos que normalmente están ocultos" },
    .{ .en = "Only allow Windows-compliant file names", .pt_br = "Permite apenas nomes de arquivos compatíveis com Windows", .pt_pt = "Permite apenas nomes de ficheiros compatíveis com Windows", .es = "Permite solo nombres de archivo compatibles con Windows" },
    .{ .en = "Prevents execution of set-user/group-ID programs (security)", .pt_br = "Impede a execução de programas set-user/group-ID (segurança)", .pt_pt = "Impede a execução de programas set-user/group-ID (segurança)", .es = "Impide ejecutar programas set-user/group-ID (seguridad)" },
    .{ .en = "Prevents interpretation of block/character devices (security)", .pt_br = "Impede a interpretação de dispositivos de bloco/caractere (segurança)", .pt_pt = "Impede a interpretação de dispositivos de bloco/caractere (segurança)", .es = "Impide interpretar dispositivos de bloques/caracteres (seguridad)" },
    .{ .en = "Sets standard file/directory permissions (rw-r--r-- / rwxr-xr-x)", .pt_br = "Define permissões padrão para arquivos/diretórios (rw-r--r-- / rwxr-xr-x)", .pt_pt = "Define permissões predefinidas para ficheiros/diretórios (rw-r--r-- / rwxr-xr-x)", .es = "Establece permisos estándar para archivos/directorios (rw-r--r-- / rwxr-xr-x)" },
    .{ .en = "Mounted at {s}", .pt_br = "Montado em {s}", .pt_pt = "Montado em {s}", .es = "Montado en {s}" },
    .{ .en = "Mount {s}", .pt_br = "Montar {s}", .pt_pt = "Montar {s}", .es = "Montar {s}" },
    .{ .en = "Edit {s}", .pt_br = "Editar {s}", .pt_pt = "Editar {s}", .es = "Editar {s}" },
    .{ .en = "Type {s} to confirm", .pt_br = "Digite {s} para confirmar", .pt_pt = "Introduza {s} para confirmar", .es = "Escribe {s} para confirmar" },
    .{ .en = "Type {s} exactly. Nothing happens until you do.", .pt_br = "Digite exatamente {s}. Nada acontecerá antes disso.", .pt_pt = "Introduza exatamente {s}. Nada acontecerá antes disso.", .es = "Escribe {s} exactamente. No ocurrirá nada hasta que lo hagas." },
    .{ .en = "Format {s}", .pt_br = "Formatar {s}", .pt_pt = "Formatar {s}", .es = "Formatear {s}" },
    .{ .en = "Everything on {s} ({s}) will be permanently destroyed.\n\nThis cannot be undone and the data cannot be recovered.{s}", .pt_br = "Tudo em {s} ({s}) será destruído permanentemente.\n\nIsso não pode ser desfeito e os dados não poderão ser recuperados.{s}", .pt_pt = "Tudo em {s} ({s}) será destruído permanentemente.\n\nIsto não pode ser anulado e os dados não poderão ser recuperados.{s}", .es = "Todo lo que hay en {s} ({s}) se destruirá permanentemente.\n\nEsto no se puede deshacer y los datos no se podrán recuperar.{s}" },
    .{ .en = "New partition on {s}", .pt_br = "Nova partição em {s}", .pt_pt = "Nova partição em {s}", .es = "Nueva partición en {s}" },
    .{ .en = "The new partition goes into whichever gap you pick below. The partitions already on the disk are left alone.", .pt_br = "A nova partição ocupará o espaço livre escolhido abaixo. As partições existentes no disco não serão alteradas.", .pt_pt = "A nova partição ocupará o espaço livre escolhido abaixo. As partições existentes no disco não serão alteradas.", .es = "La nueva partición ocupará el espacio libre que elijas abajo. Las particiones existentes no se modificarán." },
    .{ .en = "Enter a size like 500M, 20G or 50%, up to {s}", .pt_br = "Digite um tamanho como 500M, 20G ou 50%, até {s}", .pt_pt = "Introduza um tamanho como 500M, 20G ou 50%, até {s}", .es = "Escribe un tamaño como 500M, 20G o 50%, hasta {s}" },
    .{ .en = "A partition has to be at least 1M", .pt_br = "A partição deve ter pelo menos 1M", .pt_pt = "A partição deve ter pelo menos 1M", .es = "La partición debe tener al menos 1M" },
    .{ .en = "Resize {s}", .pt_br = "Redimensionar {s}", .pt_pt = "Redimensionar {s}", .es = "Redimensionar {s}" },
    .{ .en = "Resizing rewrites the partition table and the filesystem inside it. Shrinking only goes as far as the filesystem has room to give up, and a resize interrupted part-way can leave the partition unusable.", .pt_br = "Redimensionar reescreve a tabela de partições e o sistema de arquivos. A redução depende do espaço livre no sistema de arquivos, e uma interrupção pode deixar a partição inutilizável.", .pt_pt = "Redimensionar reescreve a tabela de partições e o sistema de ficheiros. A redução depende do espaço livre no sistema de ficheiros, e uma interrupção pode deixar a partição inutilizável.", .es = "Redimensionar reescribe la tabla de particiones y el sistema de archivos. Solo se puede reducir hasta donde el sistema de archivos lo permita; una interrupción puede inutilizar la partición." },
    .{ .en = "Up to {s}. The partition grows or shrinks at its end; it cannot be moved.", .pt_br = "Até {s}. A partição aumenta ou diminui pela extremidade; ela não pode ser movida.", .pt_pt = "Até {s}. A partição aumenta ou diminui pela extremidade; não pode ser movida.", .es = "Hasta {s}. La partición se amplía o reduce por el final; no se puede mover." },
    .{ .en = "There is no free space after this partition, so it can only be made smaller. Space in front of it is out of reach: a partition changes at its end only, and moving one means copying all of its data. Create a new partition in the gap instead.", .pt_br = "Não há espaço livre depois desta partição; ela só pode ser reduzida. O espaço antes dela não pode ser usado: a partição muda apenas pela extremidade, e movê-la exigiria copiar todos os dados. Crie outra partição no espaço livre.", .pt_pt = "Não há espaço livre depois desta partição; só pode ser reduzida. O espaço antes dela não pode ser usado: a partição muda apenas pela extremidade, e movê-la exigiria copiar todos os dados. Crie outra partição no espaço livre.", .es = "No hay espacio libre después de esta partición, así que solo se puede reducir. El espacio anterior no se puede usar: la partición cambia por el final y moverla implica copiar todos los datos. Crea otra partición en el espacio libre." },
    .{ .en = "Enter a size like 500M or 20G, up to {s}", .pt_br = "Digite um tamanho como 500M ou 20G, até {s}", .pt_pt = "Introduza um tamanho como 500M ou 20G, até {s}", .es = "Escribe un tamaño como 500M o 20G, hasta {s}" },
    .{ .en = "That is already its size", .pt_br = "Esse já é o tamanho atual", .pt_pt = "Esse já é o tamanho atual", .es = "Ese ya es su tamaño actual" },
    .{ .en = "Partition table on {s}", .pt_br = "Tabela de partições em {s}", .pt_pt = "Tabela de partições em {s}", .es = "Tabla de particiones en {s}" },
    .{ .en = "Create a partition table on {s}", .pt_br = "Criar tabela de partições em {s}", .pt_pt = "Criar tabela de partições em {s}", .es = "Crear tabla de particiones en {s}" },
    .{ .en = "The disk's current layout ({s}) will be discarded and everything on {s} becomes unreachable.\n\nThis cannot be undone.", .pt_br = "A organização atual do disco ({s}) será descartada e tudo em {s} ficará inacessível.\n\nIsso não pode ser desfeito.", .pt_pt = "A disposição atual do disco ({s}) será descartada e tudo em {s} ficará inacessível.\n\nIsto não pode ser anulado.", .es = "Se descartará la distribución actual del disco ({s}) y todo lo que hay en {s} quedará inaccesible.\n\nEsto no se puede deshacer." },
    .{ .en = "{d} will be deleted", .pt_br = "{d} serão excluídas", .pt_pt = "{d} serão eliminadas", .es = "Se eliminarán {d}" },
    .{ .en = "{s} will be stopped and deleted from /etc/dinit.d/.\n\nThe drive itself is not modified and can be mounted again at any time.", .pt_br = "{s} será interrompido e removido de /etc/dinit.d/.\n\nA unidade não será modificada e poderá ser montada novamente a qualquer momento.", .pt_pt = "{s} será parado e removido de /etc/dinit.d/.\n\nA unidade não será modificada e poderá ser montada novamente a qualquer momento.", .es = "Se detendrá {s} y se eliminará de /etc/dinit.d/.\n\nLa unidad no se modificará y se podrá montar de nuevo en cualquier momento." },
    .{ .en = "{s} failed: {s}", .pt_br = "Falha ao executar {s}: {s}", .pt_pt = "Falha ao executar {s}: {s}", .es = "Error al ejecutar {s}: {s}" },
    .{ .en = "Mounted {s} at {s}", .pt_br = "{s} montado em {s}", .pt_pt = "{s} montado em {s}", .es = "{s} montado en {s}" },
    .{ .en = "Saved {s}", .pt_br = "Montagem salva em {s}", .pt_pt = "Montagem guardada em {s}", .es = "Montaje guardado en {s}" },
    .{ .en = "Removed {s}", .pt_br = "{s} removido", .pt_pt = "{s} removido", .es = "{s} eliminado" },
    .{ .en = "The {s} partition will be removed from the partition table.\n\nIts contents become unreachable, and the space is left unallocated until you create a new partition there.", .pt_br = "A partição {s} será removida da tabela de partições.\n\nSeu conteúdo ficará inacessível e o espaço permanecerá não alocado até que você crie outra partição.", .pt_pt = "A partição {s} será removida da tabela de partições.\n\nO seu conteúdo ficará inacessível e o espaço permanecerá não atribuído até criar outra partição.", .es = "La partición {s} se eliminará de la tabla de particiones.\n\nSu contenido quedará inaccesible y el espacio seguirá sin asignar hasta que crees otra partición." },
    .{ .en = "Formatted {s} as {s}", .pt_br = "{s} formatado como {s}", .pt_pt = "{s} formatado como {s}", .es = "{s} formateado como {s}" },
    .{ .en = "Created a {s} table on {s}", .pt_br = "Tabela {s} criada em {s}", .pt_pt = "Tabela {s} criada em {s}", .es = "Tabla {s} creada en {s}" },
    .{ .en = "Created a partition on {s} as {s}", .pt_br = "Partição criada em {s} como {s}", .pt_pt = "Partição criada em {s} como {s}", .es = "Partición creada en {s} como {s}" },
    .{ .en = "Deleted partition {s}", .pt_br = "Partição {s} excluída", .pt_pt = "Partição {s} eliminada", .es = "Partición {s} eliminada" },
    .{ .en = "Resized {s} to {s}", .pt_br = "{s} redimensionado para {s}", .pt_pt = "{s} redimensionado para {s}", .es = "{s} redimensionado a {s}" },
    .{ .en = "Drive refresh failed: {s}", .pt_br = "Falha ao atualizar as unidades: {s}", .pt_pt = "Falha ao atualizar as unidades: {s}", .es = "Error al actualizar las unidades: {s}" },
    .{ .en = "{d} disk(s) · {d} filesystem(s)", .pt_br = "{d} discos · {d} sistemas de arquivos", .pt_pt = "{d} discos · {d} sistemas de ficheiros", .es = "{d} discos · {d} sistemas de archivos" },
    .{ .en = "{d} disk(s) · {d} filesystem(s) · {d} not connected", .pt_br = "{d} discos · {d} sistemas de arquivos · {d} não conectados", .pt_pt = "{d} discos · {d} sistemas de ficheiros · {d} não ligados", .es = "{d} discos · {d} sistemas de archivos · {d} no conectados" },
    .{ .en = "partition {d}", .pt_br = "partição {d}", .pt_pt = "partição {d}", .es = "partición {d}" },
    .{ .en = "disk · {s} · {s}", .pt_br = "disco · {s} · {s}", .pt_pt = "disco · {s} · {s}", .es = "disco · {s} · {s}" },
    .{ .en = "Create a partition in one of {d} gap(s); the largest is {s}", .pt_br = "Cria uma partição em um dos {d} espaços livres; o maior tem {s}", .pt_pt = "Cria uma partição num dos {d} espaços livres; o maior tem {s}", .es = "Crea una partición en uno de los {d} espacios libres; el mayor tiene {s}" },
    .{ .en = "{s} table", .pt_br = "tabela {s}", .pt_pt = "tabela {s}", .es = "tabla {s}" },
    .{ .en = "{s} · {d} partition(s)", .pt_br = "{s} · {d} partições", .pt_pt = "{s} · {d} partições", .es = "{s} · {d} particiones" },
    .{ .en = "{s} filesystem, no partition table", .pt_br = "sistema de arquivos {s}, sem tabela de partições", .pt_pt = "sistema de ficheiros {s}, sem tabela de partições", .es = "sistema de archivos {s}, sin tabla de particiones" },
    .{ .en = "{s} of free space", .pt_br = "{s} de espaço livre", .pt_pt = "{s} de espaço livre", .es = "{s} de espacio libre" },
    .{ .en = "{s} before {s}", .pt_br = "{s} antes de {s}", .pt_pt = "{s} antes de {s}", .es = "{s} antes de {s}" },
    .{ .en = "{s} after {s}", .pt_br = "{s} depois de {s}", .pt_pt = "{s} depois de {s}", .es = "{s} después de {s}" },
    .{ .en = "{s} between {s} and {s}", .pt_br = "{s} entre {s} e {s}", .pt_pt = "{s} entre {s} e {s}", .es = "{s} entre {s} y {s}" },
    .{ .en = "disk · {s} · {s} · {s}", .pt_br = "disco · {s} · {s} · {s}", .pt_pt = "disco · {s} · {s} · {s}", .es = "disco · {s} · {s} · {s}" },
    .{ .en = "{s} · {s} free", .pt_br = "{s} · {s} livres", .pt_pt = "{s} · {s} livres", .es = "{s} · {s} libres" },
    .{ .en = "mount unit · {s}", .pt_br = "serviço de montagem · {s}", .pt_pt = "serviço de montagem · {s}", .es = "servicio de montaje · {s}" },
    .{ .en = "mount unit · {s} · {s}", .pt_br = "serviço de montagem · {s} · {s}", .pt_pt = "serviço de montagem · {s} · {s}", .es = "servicio de montaje · {s} · {s}" },
    .{ .en = "Active, mounted at {s}", .pt_br = "Ativo, montado em {s}", .pt_pt = "Ativo, montado em {s}", .es = "Activo, montado en {s}" },
    .{ .en = "active", .pt_br = "ativo", .pt_pt = "ativo", .es = "activo" },
    .{ .en = "inactive", .pt_br = "inativo", .pt_pt = "inativo", .es = "inactivo" },
    .{ .en = "mounted", .pt_br = "montado", .pt_pt = "montado", .es = "montado" },
    .{ .en = "dead", .pt_br = "parado", .pt_pt = "parado", .es = "detenido" },
    .{ .en = "unknown", .pt_br = "desconhecido", .pt_pt = "desconhecido", .es = "desconocido" },
    .{ .en = "A Pori mount unit points at this drive's UUID, which the new filesystem replaces. Remove the mount unit afterwards so it does not fail at boot.", .pt_br = "Um serviço de montagem do Pori aponta para o UUID desta unidade, que será substituído pelo novo sistema de arquivos. Remova o serviço depois para evitar falhas na inicialização.", .pt_pt = "Um serviço de montagem do Pori aponta para o UUID desta unidade, que será substituído pelo novo sistema de ficheiros. Remova o serviço depois para evitar falhas no arranque.", .es = "Un servicio de montaje de Pori apunta al UUID de esta unidad, que el nuevo sistema de archivos sustituirá. Elimina el servicio después para evitar fallos al arrancar." },
    .{ .en = "out of memory", .pt_br = "memória insuficiente", .pt_pt = "memória insuficiente", .es = "memoria insuficiente" },
    .{ .en = "cannot reach the system bus", .pt_br = "não foi possível acessar o barramento do sistema", .pt_pt = "não foi possível aceder ao barramento do sistema", .es = "no se puede acceder al bus del sistema" },
    .{ .en = "UDisks2 created no partition", .pt_br = "O UDisks2 não criou nenhuma partição", .pt_pt = "O UDisks2 não criou nenhuma partição", .es = "UDisks2 no creó ninguna partición" },
    .{ .en = "Partition created, but formatting it failed", .pt_br = "Partição criada, mas a formatação falhou", .pt_pt = "Partição criada, mas a formatação falhou", .es = "Se creó la partición, pero falló el formateo" },
    .{ .en = "Partition created, but formatting it failed: {s}", .pt_br = "Partição criada, mas a formatação falhou: {s}", .pt_pt = "Partição criada, mas a formatação falhou: {s}", .es = "Se creó la partición, pero falló el formateo: {s}" },
};

// Format strings must remain comptime so Zig checks argument types and counts.
// Looking up the literal at comptime preserves that guarantee for every locale.
pub fn template(comptime locale: Language, comptime text: []const u8) []const u8 {
    @setEvalBranchQuota(50000);
    inline for (catalog) |entry| {
        if (std.mem.eql(u8, text, entry.en)) return switch (locale) {
            .pt_br => entry.pt_br,
            .pt_pt => entry.pt_pt,
            .es => entry.es,
            .en => entry.en,
        };
    }
    return text;
}

pub fn format(allocator: std.mem.Allocator, locale: Language, comptime text: []const u8, args: anytype) ![]u8 {
    return switch (locale) {
        .en => std.fmt.allocPrint(allocator, text, args),
        .pt_br => std.fmt.allocPrint(allocator, comptime template(.pt_br, text), args),
        .pt_pt => std.fmt.allocPrint(allocator, comptime template(.pt_pt, text), args),
        .es => std.fmt.allocPrint(allocator, comptime template(.es, text), args),
    };
}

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

test "previously untranslated warnings, option help and dynamic templates" {
    const warning = "The new partition goes into whichever gap you pick below. " ++
        "The partitions already on the disk are left alone.";
    try std.testing.expectEqualStrings(
        "A nova partição ocupará o espaço livre escolhido abaixo. As partições existentes no disco não serão alteradas.",
        tr(.pt_br, warning),
    );
    try std.testing.expectEqualStrings("Monta com as permissões do utilizador", tr(.pt_pt, "Mount with your user permissions"));
    try std.testing.expectEqualStrings("Muestra archivos que normalmente están ocultos", tr(.es, "Show otherwise hidden files"));
    try std.testing.expectEqualStrings("Escribe {s} para confirmar", template(.es, "Type {s} to confirm"));
    try std.testing.expectEqualStrings("Partição {s} eliminada", template(.pt_pt, "Deleted partition {s}"));
    const confirmed = try std.fmt.allocPrint(std.testing.allocator, template(.pt_br, "Type {s} to confirm"), .{"/dev/nvme0n1"});
    defer std.testing.allocator.free(confirmed);
    try std.testing.expectEqualStrings("Digite /dev/nvme0n1 para confirmar", confirmed);
    const status = try std.fmt.allocPrint(std.testing.allocator, template(.es, "{d} disk(s) · {d} filesystem(s)"), .{ 2, 4 });
    defer std.testing.allocator.free(status);
    try std.testing.expectEqualStrings("2 discos · 4 sistemas de archivos", status);
    try std.testing.expectEqualStrings("Sistema desconhecido", tr(.pt_br, "Sistema desconhecido"));
    try std.testing.expectEqualStrings("/mnt/Games", tr(.es, "/mnt/Games"));
    const failure = try format(std.testing.allocator, .es, "Partition created, but formatting it failed: {s}", .{"/dev/nvme0n1"});
    defer std.testing.allocator.free(failure);
    try std.testing.expectEqualStrings("Se creó la partición, pero falló el formateo: /dev/nvme0n1", failure);
    try std.testing.expectEqualStrings("memória insuficiente", tr(.pt_br, "out of memory"));
}
