// Atlas 0.16.1 renders its pywebview shell with literal English strings, independently
// of the Python catalogs. Translate UI chrome as it is rendered; never translate data
// returned by package providers unless it exactly matches a UI label.
(() => {
    const ptBR = {
        'Atlas - Application Manager': 'Atlas - Gerenciador de aplicativos',
        'Starting Atlas…': 'Iniciando Atlas…',
        'Dashboard': 'Painel', 'Browse': 'Explorar', 'Installed': 'Instalados',
        'Updates': 'Atualizações', 'News': 'Notícias', 'Disk': 'Disco',
        'Health': 'Saúde', 'Activity': 'Atividade', 'Permissions': 'Permissões',
        'Settings': 'Configurações', 'Update All': 'Atualizar tudo',
        'Cleanup Orphans': 'Limpar órfãos', 'Select': 'Selecionar',
        'Exit Select': 'Sair da seleção', 'Queue (0)': 'Fila (0)',
        'All Types': 'Todos os tipos', 'Relevance': 'Relevância',
        'Votes': 'Votos', 'Popularity': 'Popularidade',
        'Recently updated': 'Atualizados recentemente', 'Name (A–Z)': 'Nome (A–Z)',
        'Loading applications...': 'Carregando aplicativos...',
        'No applications found': 'Nenhum aplicativo encontrado',
        'Try adjusting your search or filters.': 'Tente ajustar a busca ou os filtros.',
        'Everything is up to date': 'Tudo está atualizado',
        'No updates are available right now.': 'Não há atualizações disponíveis agora.',
        'No installed packages match': 'Nenhum pacote instalado corresponde à busca',
        'Try clearing the type filter.': 'Tente limpar o filtro de tipo.',
        'Overview': 'Visão geral', 'Details': 'Detalhes',
        'Dependencies': 'Dependências', 'History': 'Histórico',
        'Installed files': 'Arquivos instalados', 'AUR comments': 'Comentários do AUR',
        'Close': 'Fechar', 'Install': 'Instalar', 'Uninstall': 'Desinstalar',
        'Update': 'Atualizar', 'Downgrade': 'Reverter versão',
        'Yes': 'Sim', 'No': 'Não', 'Confirm': 'Confirmar', 'Cancel': 'Cancelar',
        'Operation': 'Operação', 'Copy log': 'Copiar registro',
        'Raw output': 'Saída bruta', 'Working…': 'Em andamento…',
        'Failed': 'Falhou', 'Success': 'Concluído',
        'Completed with warnings': 'Concluído com avisos',
        'No description available for this package.': 'Não há descrição disponível para este pacote.',
        'Search for applications (AppImage, Flatpak, AUR, Web)...': 'Buscar aplicativos (AppImage, Flatpak, AUR, Web)...',
        'Refresh package listings': 'Atualizar lista de pacotes',
        'Toggle theme': 'Alternar tema', 'Toggle light/dark theme': 'Alternar tema claro/escuro',
        'Keyboard shortcuts': 'Atalhos de teclado', 'Show keyboard shortcuts': 'Mostrar atalhos de teclado',
        'Review your install queue': 'Revisar a fila de instalação',
        'Sort by': 'Ordenar por', 'Layout': 'Layout',
        'Grid view': 'Visualização em grade', 'List view': 'Visualização em lista',
        'Theme': 'Tema', 'Accent color': 'Cor de destaque',
        'Color theme - applies immediately': 'Tema de cores - aplicado imediatamente',
        'Highlight color - applies immediately': 'Cor de destaque - aplicada imediatamente',
        'Light': 'Claro', 'Dark': 'Escuro', 'High Contrast': 'Alto contraste',
        'Search for this package': 'Buscar este pacote',
        'Config files': 'Arquivos de configuração',
        'System health': 'Saúde do sistema',
        'No additional properties available.': 'Não há propriedades adicionais disponíveis.'
    };
    const ptPT = {
        ...ptBR,
        'Atlas - Application Manager': 'Atlas - Gestor de aplicações',
        'Starting Atlas…': 'A iniciar o Atlas…',
        'Dashboard': 'Painel', 'Browse': 'Explorar', 'Installed': 'Instalados',
        'Settings': 'Definições', 'Update All': 'Atualizar tudo',
        'Loading applications...': 'A carregar aplicações...',
        'No applications found': 'Nenhuma aplicação encontrada',
        'Try adjusting your search or filters.': 'Tente ajustar a pesquisa ou os filtros.',
        'No installed packages match': 'Nenhum pacote instalado corresponde à pesquisa',
        'Search for applications (AppImage, Flatpak, AUR, Web)...': 'Pesquisar aplicações (AppImage, Flatpak, AUR, Web)...',
        'Search for this package': 'Pesquisar este pacote'
    };
    const es = {
        'Atlas - Application Manager': 'Atlas - Gestor de aplicaciones',
        'Starting Atlas…': 'Iniciando Atlas…',
        'Dashboard': 'Panel', 'Browse': 'Explorar', 'Installed': 'Instalados',
        'Updates': 'Actualizaciones', 'News': 'Noticias', 'Disk': 'Disco',
        'Health': 'Salud', 'Activity': 'Actividad', 'Permissions': 'Permisos',
        'Settings': 'Configuración', 'Update All': 'Actualizar todo',
        'Cleanup Orphans': 'Limpiar huérfanos', 'Select': 'Seleccionar',
        'Exit Select': 'Salir de la selección', 'Queue (0)': 'Cola (0)',
        'All Types': 'Todos los tipos', 'Relevance': 'Relevancia',
        'Votes': 'Votos', 'Popularity': 'Popularidad',
        'Recently updated': 'Actualizados recientemente', 'Name (A–Z)': 'Nombre (A–Z)',
        'Loading applications...': 'Cargando aplicaciones...',
        'No applications found': 'No se encontraron aplicaciones',
        'Try adjusting your search or filters.': 'Prueba a ajustar la búsqueda o los filtros.',
        'Everything is up to date': 'Todo está actualizado',
        'No updates are available right now.': 'No hay actualizaciones disponibles ahora.',
        'No installed packages match': 'Ningún paquete instalado coincide con la búsqueda',
        'Try clearing the type filter.': 'Prueba a quitar el filtro de tipo.',
        'Overview': 'Resumen', 'Details': 'Detalles',
        'Dependencies': 'Dependencias', 'History': 'Historial',
        'Installed files': 'Archivos instalados', 'AUR comments': 'Comentarios de AUR',
        'Close': 'Cerrar', 'Install': 'Instalar', 'Uninstall': 'Desinstalar',
        'Update': 'Actualizar', 'Downgrade': 'Volver a la versión anterior',
        'Yes': 'Sí', 'No': 'No', 'Confirm': 'Confirmar', 'Cancel': 'Cancelar',
        'Operation': 'Operación', 'Copy log': 'Copiar registro',
        'Raw output': 'Salida sin procesar', 'Working…': 'En curso…',
        'Failed': 'Falló', 'Success': 'Completado',
        'Completed with warnings': 'Completado con avisos',
        'No description available for this package.': 'No hay descripción disponible para este paquete.',
        'Search for applications (AppImage, Flatpak, AUR, Web)...': 'Buscar aplicaciones (AppImage, Flatpak, AUR, Web)...',
        'Refresh package listings': 'Actualizar lista de paquetes',
        'Toggle theme': 'Cambiar tema', 'Toggle light/dark theme': 'Cambiar tema claro/oscuro',
        'Keyboard shortcuts': 'Atajos de teclado', 'Show keyboard shortcuts': 'Mostrar atajos de teclado',
        'Review your install queue': 'Revisar la cola de instalación',
        'Sort by': 'Ordenar por', 'Layout': 'Diseño',
        'Grid view': 'Vista de cuadrícula', 'List view': 'Vista de lista',
        'Theme': 'Tema', 'Accent color': 'Color de acento',
        'Color theme - applies immediately': 'Tema de color - se aplica al instante',
        'Highlight color - applies immediately': 'Color de acento - se aplica al instante',
        'Light': 'Claro', 'Dark': 'Oscuro', 'High Contrast': 'Alto contraste',
        'Search for this package': 'Buscar este paquete',
        'Config files': 'Archivos de configuración',
        'System health': 'Salud del sistema',
        'No additional properties available.': 'No hay propiedades adicionales disponibles.'
    };

    // Additional labels from the pinned 0.16.1 index.html/main.js. Keep provider
    // package descriptions and user-authored text out of the translation table.
    const extraLabels = {
        'Previous screenshot': ['Captura anterior', 'Captura anterior'],
        'Next screenshot': ['Próxima captura', 'Siguiente captura'],
        'Close terminal': ['Fechar terminal', 'Cerrar terminal'],
        'Copy the full log to the clipboard': ['Copiar o registro completo para a área de transferência', 'Copiar el registro completo al portapapeles'],
        'Package history': ['Histórico do pacote', 'Historial del paquete'],
        'Version history': ['Histórico de versões', 'Historial de versiones'],
        'View on AUR ↗': ['Ver no AUR ↗', 'Ver en AUR ↗'],
        'View on Flathub ↗': ['Ver no Flathub ↗', 'Ver en Flathub ↗'],
        'View package page ↗': ['Ver página do pacote ↗', 'Ver página del paquete ↗'],
        '⧉ Copy': ['⧉ Copiar', '⧉ Copiar'],
        '⧉ Copy command': ['⧉ Copiar comando', '⧉ Copiar comando'],
        'Install queue': ['Fila de instalação', 'Cola de instalación'],
        'Packages you’ve collected to install together. They install in one batch through the normal confirmation flow.': [
            'Pacotes reunidos para instalação conjunta. Serão instalados em lote após a confirmação.',
            'Paquetes reunidos para instalarlos juntos. Se instalarán en un lote tras la confirmación.'],
        'Clear': ['Limpar', 'Vaciar'],
        'Install all': ['Instalar tudo', 'Instalar todo'],
        'Install Selected': ['Instalar selecionados', 'Instalar seleccionados'],
        'Uninstall Selected': ['Desinstalar selecionados', 'Desinstalar seleccionados'],
        'Authentication required': ['Autenticação necessária', 'Autenticación necesaria'],
        'Password': ['Senha', 'Contraseña'],
        'Authenticate': ['Autenticar', 'Autenticar'],
        'Arch news before upgrading': ['Notícias do Arch antes de atualizar', 'Noticias de Arch antes de actualizar'],
        'New since your last sync - please review before a full upgrade, in case any needs manual intervention.': [
            'Novidades desde a última sincronização: revise-as antes de atualizar tudo, pois algumas podem exigir intervenção manual.',
            'Novedades desde la última sincronización: revíselas antes de actualizar todo, por si alguna requiere intervención manual.'],
        'Proceed with upgrade': ['Prosseguir com a atualização', 'Continuar con la actualización'],
        'Install package?': ['Instalar pacote?', '¿Instalar el paquete?'],
        "Here's what this will do. The full dependency set is resolved at install time.": [
            'Veja o que acontecerá. O conjunto completo de dependências é resolvido durante a instalação.',
            'Esto es lo que sucederá. El conjunto completo de dependencias se resuelve al instalar.'],
        "Here's what removing this will do.": ['Veja o que acontecerá ao remover este pacote.', 'Esto es lo que sucederá al quitar el paquete.'],
        "Here's what rolling this back will do.": ['Veja o que acontecerá ao reverter a versão.', 'Esto es lo que sucederá al volver a la versión anterior.'],
        "Here's what updating this will do.": ['Veja o que acontecerá ao atualizar este pacote.', 'Esto es lo que sucederá al actualizar el paquete.'],
        "Here's everything that will be upgraded.": ['Veja tudo o que será atualizado.', 'Esto es todo lo que se actualizará.'],
        '📄 View PKGBUILD': ['📄 Ver PKGBUILD', '📄 Ver PKGBUILD'],
        'Command palette': ['Paleta de comandos', 'Paleta de comandos'],
        'Type a command or page…': ['Digite um comando ou uma página…', 'Escriba un comando o una página…'],
        'Read on archlinux.org ↗': ['Ler em archlinux.org ↗', 'Leer en archlinux.org ↗'],
        'Click to copy command': ['Clique para copiar o comando', 'Haga clic para copiar el comando'],
        '⧉ Click to copy command': ['⧉ Clique para copiar o comando', '⧉ Haga clic para copiar el comando'],
        'Copied command': ['Comando copiado', 'Comando copiado'],
        'Invalid URL': ['URL inválida', 'URL no válida'],
        'Atlas refused to open a non-http(s) URL.': ['O Atlas não abriu uma URL que não usa HTTP(S).', 'Atlas no abrió una URL que no utiliza HTTP(S).'],
        'Failed to communicate with backend:': ['Falha na comunicação com o serviço:', 'Falló la comunicación con el servicio:'],
        '✗ Operation failed.': ['✗ A operação falhou.', '✗ La operación falló.'],
        'The main package was installed': ['O pacote principal foi instalado', 'Se instaló el paquete principal'],
        'Nothing to copy': ['Nada para copiar', 'Nada que copiar'],
        'The log is empty': ['O registro está vazio', 'El registro está vacío'],
        'Copied': ['Copiado', 'Copiado'],
        'Full log copied to the clipboard': ['Registro completo copiado para a área de transferência', 'Registro completo copiado al portapapeles'],
        'Enter your password:': ['Digite sua senha:', 'Escriba su contraseña:'],
        'Notice': ['Aviso', 'Aviso'],
        'No command': ['Nenhum comando', 'Ningún comando'],
        'No equivalent one-liner for this action': ['Não há um comando equivalente para esta ação', 'No hay un comando equivalente para esta acción'],
        'Nothing selected': ['Nada selecionado', 'Nada seleccionado'],
        '✓ Copied': ['✓ Copiado', '✓ Copiado'],
        '✓ Queued': ['✓ Na fila', '✓ En cola'],
        '＋ Queue': ['＋ Adicionar à fila', '＋ Añadir a la cola'],
        'Add to install queue': ['Adicionar à fila de instalação', 'Añadir a la cola de instalación'],
        'Remove from install queue': ['Remover da fila de instalação', 'Quitar de la cola de instalación'],
        'Could not queue this package.': ['Não foi possível adicionar este pacote à fila.', 'No se pudo añadir este paquete a la cola.'],
        'All queued packages were installed.': ['Todos os pacotes da fila foram instalados.', 'Se instalaron todos los paquetes de la cola.'],
        'No description available': ['Nenhuma descrição disponível', 'No hay descripción disponible'],
        'Available from': ['Disponível em', 'Disponible en'],
        'Sources to update': ['Fontes a atualizar', 'Orígenes que actualizar'],
        'Reputation:': ['Reputação:', 'Reputación:'],
        'official repo': ['repositório oficial', 'repositorio oficial'],
        'AUR with warnings': ['AUR com avisos', 'AUR con advertencias'],
        'Direct requirements': ['Dependências diretas', 'Dependencias directas'],
        'Optional': ['Opcionais', 'Opcionales'],
        'Read': ['Ler', 'Leer'],
        'package': ['pacote', 'paquete'],
        'No maintainer': ['Sem mantenedor', 'Sin responsable'],
        'Changed since your last build': ['Alterações desde a última compilação', 'Cambios desde la última compilación'],
        'Lines worth a look': ['Linhas que merecem atenção', 'Líneas que conviene revisar'],
        'Maintainer': ['Mantenedor', 'Responsable'],
        'Contributors': ['Colaboradores', 'Colaboradores'],
        'Upstream': ['Projeto original', 'Proyecto original'],
        'Checksums': ['Somas de verificação', 'Sumas de verificación'],
        'Nothing flagged by the heuristic scan': ['Nenhum alerta na análise heurística', 'Ninguna alerta en el análisis heurístico'],
        'Heuristic hints only — NOT a safety check. Read the PKGBUILD.': [
            'Apenas sugestões heurísticas — NÃO são uma verificação de segurança. Leia o PKGBUILD.',
            'Solo indicios heurísticos — NO son una comprobación de seguridad. Lea el PKGBUILD.'],
        'Couldn’t load the PKGBUILD': ['Não foi possível carregar o PKGBUILD', 'No se pudo cargar el PKGBUILD'],
        'AUR may be unreachable, or this package has no published PKGBUILD. You can read it on the AUR.': [
            'O AUR pode estar indisponível ou este pacote não tem um PKGBUILD publicado. Consulte-o no AUR.',
            'Es posible que AUR no esté disponible o que este paquete no tenga un PKGBUILD publicado. Consúltelo en AUR.'],
        'Permission editing is only available for installed Flatpaks': [
            'Só é possível editar permissões de Flatpaks instalados',
            'Solo se pueden editar los permisos de Flatpaks instalados'],
        'No installed Flatpaks': ['Nenhum Flatpak instalado', 'No hay Flatpaks instalados'],
        'Install a Flatpak app and you can manage its sandbox permissions here.': [
            'Instale um Flatpak para gerenciar aqui as permissões do ambiente isolado.',
            'Instale un Flatpak para administrar aquí los permisos del entorno aislado.'],
        'Filesystem': ['Sistema de arquivos', 'Sistema de archivos'],
        'Bus': ['Barramento', 'Bus'],
        'Environment': ['Ambiente', 'Entorno'],
        'A path, e.g. ~/Projects or /mnt/data': ['Um caminho, ex.: ~/Projetos ou /mnt/dados', 'Una ruta, p. ej., ~/Proyectos o /mnt/datos'],
        'A D-Bus name, e.g. org.freedesktop.Notifications': [
            'Um nome D-Bus, ex.: org.freedesktop.Notifications',
            'Un nombre D-Bus, p. ej., org.freedesktop.Notifications'],
        'Variable, e.g. GTK_THEME': ['Variável, ex.: GTK_THEME', 'Variable, p. ej., GTK_THEME'],
        'Value': ['Valor', 'Valor'],
        'Reset to defaults': ['Restaurar padrões', 'Restablecer valores predeterminados'],
        'Show diff': ['Mostrar diferenças', 'Mostrar diferencias'],
        'Hide diff': ['Ocultar diferenças', 'Ocultar diferencias'],
        'Filter installed files': ['Filtrar arquivos instalados', 'Filtrar archivos instalados'],
        '🔍 Filter files…': ['🔍 Filtrar arquivos…', '🔍 Filtrar archivos…'],
        'Open full Activity history': ['Abrir histórico completo de atividades', 'Abrir historial completo de actividad'],
        'View PKGBUILD': ['Ver PKGBUILD', 'Ver PKGBUILD'],
        'Batch Installing': ['Instalando em lote', 'Instalando en lote'],
        'Batch Uninstalling': ['Desinstalando em lote', 'Desinstalando en lote'],
        'Batch operation failed': ['A operação em lote falhou', 'Falló la operación por lotes'],
        'Selected packages installed': ['Pacotes selecionados instalados', 'Paquetes seleccionados instalados'],
        'Selected packages removed': ['Pacotes selecionados removidos', 'Paquetes seleccionados eliminados'],
        'Selected packages uninstalled': ['Pacotes selecionados desinstalados', 'Paquetes seleccionados desinstalados'],
        'Busy': ['Ocupado', 'Ocupado'],
        'Another operation is already running': ['Já existe uma operação em andamento', 'Ya hay una operación en curso'],
        'Preparing update': ['Preparando atualização', 'Preparando actualización'],
        'Upgrade cancelled': ['Atualização cancelada', 'Actualización cancelada'],
        'Nothing was changed': ['Nada foi alterado', 'No se cambió nada'],
        'Review the Arch news, then run Update All again': [
            'Leia as notícias do Arch e execute Atualizar tudo novamente',
            'Lea las noticias de Arch y vuelva a ejecutar Actualizar todo'],
        'Updating All': ['Atualizando tudo', 'Actualizando todo'],
        'Starting system packages upgrade...': ['Iniciando atualização dos pacotes do sistema...', 'Iniciando la actualización de los paquetes del sistema...'],
        'System upgrade finished': ['Atualização do sistema concluída', 'Actualización del sistema completada'],
        'Bulk upgrade failed': ['Falha na atualização em lote', 'Falló la actualización por lotes'],
        'Nothing to clean': ['Nada para limpar', 'Nada que limpiar'],
        'There are no orphan packages to remove': ['Não há pacotes órfãos para remover', 'No hay paquetes huérfanos que eliminar'],
        'No packages were selected to remove': ['Nenhum pacote foi selecionado para remoção', 'No se seleccionaron paquetes para eliminar'],
        'Orphan Cleanup': ['Limpeza de órfãos', 'Limpieza de huérfanos'],
        'Orphan cleanup failed': ['A limpeza de órfãos falhou', 'Falló la limpieza de huérfanos'],
        'Cleaning cache': ['Limpando cache', 'Limpiando la caché'],
        'Removing old cached packages…': ['Removendo pacotes antigos do cache…', 'Eliminando paquetes antiguos de la caché…'],
        'Flatpak cleanup': ['Limpeza do Flatpak', 'Limpieza de Flatpak'],
        'Removing unused runtimes…': ['Removendo ambientes de execução não utilizados…', 'Eliminando entornos de ejecución sin usar…'],
        'Unused Flatpak runtimes removed': ['Ambientes de execução Flatpak não utilizados removidos', 'Entornos de ejecución Flatpak sin usar eliminados'],
        'Unused Flatpak runtimes': ['Ambientes de execução Flatpak não utilizados', 'Entornos de ejecución Flatpak sin usar'],
        'Unused Flatpak runtimes can be cleaned': ['É possível limpar ambientes de execução Flatpak não utilizados', 'Se pueden limpiar los entornos de ejecución Flatpak sin usar'],
        'Database sync': ['Sincronização de bases de dados', 'Sincronización de bases de datos'],
        'Mirror list': ['Lista de espelhos', 'Lista de réplicas'],
        'Pacman lock': ['Bloqueio do pacman', 'Bloqueo de pacman'],
        'Keyring freshness': ['Atualização do chaveiro', 'Actualización del llavero'],
        'AUR index': ['Índice AUR', 'Índice AUR'],
        'Config files (.pacnew)': ['Arquivos de configuração (.pacnew)', 'Archivos de configuración (.pacnew)'],
        'Orphan packages': ['Pacotes órfãos', 'Paquetes huérfanos'],
        'Package cache': ['Cache de pacotes', 'Caché de paquetes'],
        'Flatpak runtimes': ['Ambientes de execução Flatpak', 'Entornos de ejecución Flatpak'],
        'AUR clean-chroot builds': ['Compilações AUR em ambiente isolado', 'Compilaciones AUR en entorno aislado'],
        'Removed the stale lock': ['Bloqueio antigo removido', 'Se eliminó el bloqueo obsoleto'],
        'No lock to remove': ['Nenhum bloqueio para remover', 'No hay ningún bloqueo que eliminar'],
        'Refreshing the AUR package index…': ['Atualizando o índice de pacotes AUR…', 'Actualizando el índice de paquetes AUR…'],
        'AUR package index refreshed': ['Índice de pacotes AUR atualizado', 'Índice de paquetes AUR actualizado'],
        'Audit rules': ['Regras de auditoria', 'Reglas de auditoría'],
        'Sampling live AUR PKGBUILDs — this can take a moment…': [
            'Analisando PKGBUILDs do AUR — isso pode levar algum tempo…',
            'Analizando PKGBUILDs de AUR — esto puede tardar un momento…'],
        'Couldn’t check system health': ['Não foi possível verificar a saúde do sistema', 'No se pudo comprobar el estado del sistema'],
        'Something went wrong gathering the checks. Try again.': [
            'Ocorreu um erro ao coletar as verificações. Tente novamente.',
            'Ocurrió un error al recopilar las comprobaciones. Inténtelo de nuevo.'],
        'Safe to discard': ['Seguro descartar', 'Se puede descartar'],
        'Review carefully': ['Revisar com atenção', 'Revisar con atención'],
        'System-critical config — read the diff before merging.': [
            'Configuração essencial do sistema — leia as diferenças antes de mesclar.',
            'Configuración esencial del sistema — lea las diferencias antes de combinar.'],
        'Review and merge when convenient.': ['Revise e mescle quando for conveniente.', 'Revise y combine cuando le convenga.'],
        'No .pacnew/.pacsave files': ['Nenhum arquivo .pacnew/.pacsave', 'No hay archivos .pacnew/.pacsave'],
        'Opened pacdiff in a terminal — merge the files there': [
            'O pacdiff foi aberto no terminal — mescle os arquivos nele',
            'Se abrió pacdiff en una terminal — combine los archivos allí'],
        'Applied the .pacnew and removed it': ['O .pacnew foi aplicado e removido', 'Se aplicó y eliminó el archivo .pacnew'],
        'Discarded the .pacnew': ['O .pacnew foi descartado', 'Se descartó el archivo .pacnew'],
        'Today': ['Hoje', 'Hoy'],
        'Yesterday': ['Ontem', 'Ayer'],
        'Earlier this week': ['No início desta semana', 'A principios de esta semana'],
        'Older': ['Mais antigo', 'Anterior'],
        'Reinstall': ['Reinstalar', 'Reinstalar'],
        'No activity yet': ['Nenhuma atividade ainda', 'Todavía no hay actividad'],
        'Installs, updates, and removals you make in Atlas will show up here.': [
            'Instalações, atualizações e remoções feitas no Atlas serão exibidas aqui.',
            'Las instalaciones, actualizaciones y eliminaciones hechas en Atlas aparecerán aquí.'],
        'Filter by source': ['Filtrar por origem', 'Filtrar por origen'],
        'Filter by name…': ['Filtrar por nome…', 'Filtrar por nombre…'],
        'Filter activity by package name': ['Filtrar atividade pelo nome do pacote', 'Filtrar actividad por nombre de paquete'],
        'No matching activity': ['Nenhuma atividade correspondente', 'No hay actividad coincidente'],
        'Try a different filter or clear the search.': ['Tente outro filtro ou limpe a busca.', 'Pruebe otro filtro o borre la búsqueda.'],
        'Activity exported': ['Atividade exportada', 'Actividad exportada'],
        'Activity cleared': ['Atividades apagadas', 'Actividad borrada'],
        'The activity log is now empty.': ['O histórico de atividades está vazio.', 'El historial de actividad está vacío.'],
        'Couldn’t load Arch news': ['Não foi possível carregar as notícias do Arch', 'No se pudieron cargar las noticias de Arch'],
        'No recent Arch news': ['Nenhuma notícia recente do Arch', 'No hay noticias recientes de Arch'],
        'Couldn’t load categories': ['Não foi possível carregar as categorias', 'No se pudieron cargar las categorías'],
        'No category data available yet': ['Ainda não há categorias disponíveis', 'Aún no hay categorías disponibles'],
        'Breadcrumb': ['Navegação estrutural', 'Ruta de navegación'],
        'Nothing in this category': ['Nada nesta categoria', 'Nada en esta categoría'],
        'Couldn’t load this category': ['Não foi possível carregar esta categoria', 'No se pudo cargar esta categoría'],
        'Check your connection and try again.': ['Verifique a conexão e tente novamente.', 'Compruebe su conexión e inténtelo de nuevo.'],
        'Mirrors': ['Espelhos', 'Réplicas'],
        'Mirror regeneration cancelled': ['Atualização dos espelhos cancelada', 'Se canceló la actualización de las réplicas'],
        'Regenerating the mirror list — this can take up to a minute…': [
            'Atualizando a lista de espelhos — isso pode levar até um minuto…',
            'Actualizando la lista de réplicas — esto puede tardar hasta un minuto…'],
        'Mirror list restored from backup': ['Lista de espelhos restaurada da cópia de segurança', 'Lista de réplicas restaurada de la copia de seguridad'],
        'Restore cancelled': ['Restauração cancelada', 'Restauración cancelada'],
        'Installation started in background': ['Instalação iniciada em segundo plano', 'Instalación iniciada en segundo plano'],
        'Authentication cancelled': ['Autenticação cancelada', 'Autenticación cancelada'],
        'Application installed successfully': ['Aplicativo instalado com sucesso', 'Aplicación instalada correctamente'],
        'Installation failed': ['A instalação falhou', 'Falló la instalación'],
        'Uninstallation started': ['Desinstalação iniciada', 'Desinstalación iniciada'],
        'Application uninstalled': ['Aplicativo desinstalado', 'Aplicación desinstalada'],
        'Uninstallation failed': ['A desinstalação falhou', 'Falló la desinstalación'],
        'Update started': ['Atualização iniciada', 'Actualización iniciada'],
        'Application updated': ['Aplicativo atualizado', 'Aplicación actualizada'],
        'Update failed': ['A atualização falhou', 'Falló la actualización'],
        'Downgrade started': ['Reversão de versão iniciada', 'Reversión de versión iniciada'],
        'Application downgraded': ['Versão do aplicativo revertida', 'Se revirtió la versión de la aplicación'],
        'Downgrade failed': ['A reversão de versão falhou', 'Falló la reversión de versión'],
        'Exporting': ['Exportando', 'Exportando'],
        'Exported': ['Exportado', 'Exportado'],
        'Importing': ['Importando', 'Importando'],
        'Import Complete': ['Importação concluída', 'Importación completa'],
        'Your system name': ['Seu nome no sistema', 'Su nombre en el sistema'],
        'Saved': ['Salvo', 'Guardado'],
        'Settings updated': ['Configurações atualizadas', 'Configuración actualizada'],
        'Could not save settings': ['Não foi possível salvar as configurações', 'No se pudo guardar la configuración'],
        'Pinned': ['Fixado', 'Fijado'],
        'Package pinned successfully': ['Pacote fixado com sucesso', 'Paquete fijado correctamente'],
        'Unpinned': ['Desafixado', 'Desfijado'],
        'Package unpinned successfully': ['Pacote desafixado com sucesso', 'Paquete desfijado correctamente'],
        'Open Updates': ['Abrir atualizações', 'Abrir actualizaciones'],
        'System safety': ['Segurança do sistema', 'Seguridad del sistema'],
        'All clear': ['Tudo em ordem', 'Todo en orden'],
        'Reclaim space': ['Liberar espaço', 'Recuperar espacio'],
        'Recent activity': ['Atividade recente', 'Actividad reciente'],
        'No recent activity yet': ['Ainda não há atividades recentes', 'Aún no hay actividad reciente'],
        'AUR safety': ['Segurança do AUR', 'Seguridad de AUR'],
        'On': ['Ligado', 'Activado'],
        'Off': ['Desligado', 'Desactivado'],
        'clean-chroot builds': ['compilações em ambiente isolado', 'compilaciones en entorno aislado'],
        'Search packages…': ['Buscar pacotes…', 'Buscar paquetes…'],
        'Update all': ['Atualizar tudo', 'Actualizar todo'],
        'Clean up orphan packages': ['Limpar pacotes órfãos', 'Eliminar paquetes huérfanos'],
        'Refresh': ['Atualizar', 'Actualizar'],
        'Select multiple packages': ['Selecionar vários pacotes', 'Seleccionar varios paquetes'],
        'Regenerate mirror list': ['Atualizar lista de espelhos', 'Actualizar lista de réplicas'],
        'Open pacdiff': ['Abrir pacdiff', 'Abrir pacdiff'],
        'Export package manifest': ['Exportar lista de pacotes', 'Exportar lista de paquetes'],
        'Installing queue': ['Instalando fila', 'Instalando cola'],
        'Queue installed': ['Fila instalada', 'Cola instalada'],
        'Queue install failed': ['Falha ao instalar a fila', 'Falló la instalación de la cola'],
        'Loading settings…': ['Carregando configurações…', 'Cargando la configuración…'],
        'Could not load settings.': ['Não foi possível carregar as configurações.', 'No se pudo cargar la configuración.'],
        'not available on this system': ['indisponível neste sistema', 'no disponible en este sistema'],
        'Install level': ['Nível de instalação', 'Nivel de instalación'],
        'Ask each time': ['Perguntar sempre', 'Preguntar cada vez'],
        'System': ['Sistema', 'Sistema'],
        'User': ['Usuário', 'Usuario'],
        'Show app suggestions': ['Mostrar sugestões de aplicativos', 'Mostrar sugerencias de aplicaciones'],
        'Display recommended apps on the dashboard': ['Mostrar aplicativos recomendados no painel', 'Mostrar aplicaciones recomendadas en el panel'],
        'System notifications': ['Notificações do sistema', 'Notificaciones del sistema'],
        'Notify when long operations finish': ['Notificar quando operações longas forem concluídas', 'Avisar cuando terminen las operaciones largas'],
        'Ask to reboot after updates': ['Perguntar se deseja reiniciar após atualizações', 'Preguntar si se desea reiniciar después de actualizar'],
        'Prompt for a reboot when an update needs one': ['Sugerir reinicialização quando uma atualização a exigir', 'Solicitar un reinicio cuando una actualización lo requiera'],
        'Download app icons': ['Baixar ícones dos aplicativos', 'Descargar iconos de aplicaciones'],
        'Fetch package icons (uses the network)': ['Baixar ícones dos pacotes (usa a rede)', 'Obtener iconos de paquetes (usa la red)'],
        'Remember root password for the session': ['Lembrar a senha de administrador durante a sessão', 'Recordar la contraseña de administrador durante la sesión'],
        'Avoid re-entering it for every privileged action': ['Evita digitá-la novamente a cada ação privilegiada', 'Evita introducirla de nuevo para cada acción privilegiada'],
        'Name shown in the dashboard greeting (leave blank to use your system name)': [
            'Nome exibido na saudação do painel (deixe em branco para usar seu nome de usuário)',
            'Nombre mostrado en el saludo del panel (déjelo en blanco para usar su nombre de usuario)'],
        'Display name': ['Nome de exibição', 'Nombre mostrado'],
        'How compact cards and lists are — applies immediately': [
            'Densidade dos cartões e listas — aplicada imediatamente',
            'Densidad de tarjetas y listas — se aplica de inmediato'],
        'Display density': ['Densidade de exibição', 'Densidad de visualización'],
        'Comfortable': ['Confortável', 'Cómoda'],
        'Compact': ['Compacta', 'Compacta'],
        'Dense': ['Densa', 'Densa'],
        'Appearance': ['Aparência', 'Apariencia'],
        'System tray': ['Bandeja do sistema', 'Bandeja del sistema'],
        'Show an Atlas icon in the system tray': ['Mostrar ícone do Atlas na bandeja do sistema', 'Mostrar un icono de Atlas en la bandeja del sistema'],
        'Show tray icon': ['Mostrar ícone na bandeja', 'Mostrar icono en la bandeja'],
        'Closing the window hides Atlas to the tray instead of quitting': [
            'Fechar a janela oculta o Atlas na bandeja em vez de encerrá-lo',
            'Al cerrar la ventana, Atlas se oculta en la bandeja en vez de salir'],
        'Close to tray (keep running in background)': ['Fechar para a bandeja (manter em segundo plano)', 'Cerrar a la bandeja (seguir en segundo plano)'],
        'How often the tray checks for updates (0 = never)': ['Frequência da verificação de atualizações na bandeja (0 = nunca)', 'Frecuencia con la que la bandeja busca actualizaciones (0 = nunca)'],
        'Check for updates every (minutes, 0 = off)': [
            'Verificar atualizações a cada (minutos, 0 = desativado)',
            'Buscar actualizaciones cada (minutos, 0 = desactivado)'],
        'Tray changes take effect the next time Atlas starts.': [
            'Alterações na bandeja entrarão em vigor na próxima inicialização do Atlas.',
            'Los cambios de la bandeja surtirán efecto la próxima vez que se inicie Atlas.'],
        'Heuristically scan a PKGBUILD before building and flag suspicious lines': [
            'Analisar heurísticamente o PKGBUILD antes da compilação e sinalizar linhas suspeitas',
            'Analizar heurísticamente el PKGBUILD antes de compilar y señalar líneas sospechosas'],
        'Scan PKGBUILDs before building (AUR)': ['Analisar PKGBUILDs antes de compilar (AUR)', 'Analizar PKGBUILDs antes de compilar (AUR)'],
        'Not a safety check': ['Não é uma verificação de segurança', 'No es una comprobación de seguridad'],
        'Build AUR packages in a clean systemd-nspawn chroot (like paru/aurutils) instead of against your live system': [
            'Compilar pacotes AUR em um chroot limpo com systemd-nspawn (como paru/aurutils) em vez de usar o sistema em execução',
            'Compilar paquetes AUR en un chroot limpio con systemd-nspawn (como paru/aurutils) en vez de usar el sistema en ejecución'],
        'Build AUR packages in a clean chroot': ['Compilar pacotes AUR em um chroot limpo', 'Compilar paquetes AUR en un chroot limpio'],
        'It does not make a malicious package safe': ['Isso não torna um pacote malicioso seguro', 'Esto no hace que un paquete malicioso sea seguro'],
        'active mirror': ['espelho ativo', 'réplica activa'],
        'Runs:': ['Executa:', 'Ejecuta:'],
        'Restore backup': ['Restaurar cópia de segurança', 'Restaurar copia de seguridad'],
        'Package types': ['Tipos de pacotes', 'Tipos de paquetes'],
        'Enable the sources Atlas manages. Greyed-out types aren\'t available on this system.': [
            'Ative as fontes gerenciadas pelo Atlas. Os tipos acinzentados não estão disponíveis neste sistema.',
            'Active los orígenes que administra Atlas. Los tipos atenuados no están disponibles en este sistema.'],
        'General': ['Geral', 'General'],
        'Backup': ['Cópia de segurança', 'Copia de seguridad'],
        'Save the list of installed apps to': ['Salvar a lista de aplicativos instalados em', 'Guardar la lista de aplicaciones instaladas en'],
        '⬆ Export installed apps': ['⬆ Exportar aplicativos instalados', '⬆ Exportar aplicaciones instaladas'],
        '⬇ Import from manifest': ['⬇ Importar da lista', '⬇ Importar desde la lista'],
        'Save changes': ['Salvar alterações', 'Guardar cambios'],
        'Good morning': ['Bom dia', 'Buenos días'],
        'Good afternoon': ['Boa tarde', 'Buenas tardes'],
        'Good evening': ['Boa noite', 'Buenas noches'],
        'Checking…': ['Verificando…', 'Comprobando…'],
        'Couldn’t check': ['Não foi possível verificar', 'No se pudo comprobar'],
        'pacman database is locked': ['A base de dados do pacman está bloqueada', 'La base de datos de pacman está bloqueada'],
        'No orphan packages': ['Nenhum pacote órfão', 'No hay paquetes huérfanos'],
        'in pacman cache': ['no cache do pacman', 'en la caché de pacman'],
        'Open Disk': ['Abrir disco', 'Abrir disco'],
        'Open Activity': ['Abrir atividade', 'Abrir actividad'],
        'Builds run in an isolated chroot': ['As compilações são feitas em um chroot isolado', 'Las compilaciones se realizan en un chroot aislado'],
        'Builds run on the host': ['As compilações são feitas no sistema', 'Las compilaciones se realizan en el sistema'],
        'Install devtools to enable': ['Instale devtools para ativar', 'Instale devtools para activar'],
        'You’re all caught up — nothing needs your attention.': [
            'Tudo em dia — nada exige sua atenção.', 'Todo está al día — nada requiere su atención.'],
        '1 thing needs your attention.': ['1 item precisa de sua atenção.', '1 elemento requiere su atención.'],
        'Installed': ['Instalado', 'Instalado'],
        'Updated': ['Atualizado', 'Actualizado'],
        'Removed': ['Removido', 'Eliminado'],
        'Downgraded': ['Versão revertida', 'Versión revertida'],
        'failed': ['falhou', 'falló'],
        'Clean cache': ['Limpar cache', 'Limpiar caché'],
        'Remove unused': ['Remover não utilizados', 'Eliminar los que no se usan'],
        'Reclaim space': ['Liberar espaço', 'Recuperar espacio'],
        'Filter by source': ['Filtrar por origem', 'Filtrar por origen'],
        'Filter files': ['Filtrar arquivos', 'Filtrar archivos'],
        'High Contrast': ['Alto contraste', 'Alto contraste'],
        'Nord': ['Nord', 'Nord'],
        'Solarized Dark': ['Solarized escuro', 'Solarized oscuro'],
        'Indigo accent': ['Destaque índigo', 'Acento índigo'],
        'Blue accent': ['Destaque azul', 'Acento azul'],
        'Teal accent': ['Destaque verde-azulado', 'Acento verde azulado'],
        'Green accent': ['Destaque verde', 'Acento verde'],
        'Rose accent': ['Destaque rosa', 'Acento rosa'],
        'Amber accent': ['Destaque âmbar', 'Acento ámbar'],
        'A file couldn’t be fetched - a mirror may be down or you’re offline. Refresh mirrors / check your connection and retry.': [
            'Não foi possível baixar um arquivo — um espelho pode estar fora do ar ou você pode estar offline. Atualize os espelhos, verifique a conexão e tente novamente.',
            'No se pudo descargar un archivo — puede que una réplica esté caída o que no haya conexión. Actualice las réplicas, compruebe la conexión e inténtelo de nuevo.'],
        'A package signature couldn’t be verified. Update the keyring (e.g. archlinux-keyring) and retry.': [
            'Não foi possível verificar a assinatura de um pacote. Atualize o chaveiro (por exemplo, archlinux-keyring) e tente novamente.',
            'No se pudo verificar la firma de un paquete. Actualice el llavero (p. ej., archlinux-keyring) e inténtelo de nuevo.'],
        'A package would overwrite files owned by another. The log lists the files - resolve the conflict before retrying.': [
            'Um pacote substituiria arquivos de outro. Consulte o registro e resolva o conflito antes de tentar novamente.',
            'Un paquete sobrescribiría archivos de otro. Consulte el registro y resuelva el conflicto antes de intentarlo de nuevo.'],
        'A required dependency couldn’t be found or satisfied (see the log).': [
            'Uma dependência obrigatória não foi encontrada ou não pôde ser satisfeita (veja o registro).',
            'No se encontró o no se pudo satisfacer una dependencia necesaria (consulte el registro).'],
        'A self-contained AppImage - portable but not sandboxed; trust the source.': [
            'Um AppImage independente — portátil, mas não isolado; confie apenas na fonte.',
            'Un AppImage independiente — portátil, pero no aislado; confíe en su origen.'],
        'AUR builds:': ['Compilações AUR:', 'Compilaciones AUR:'],
        'Add': ['Adicionar', 'Añadir'],
        'Advisory, not a verdict.': ['É um conselho, não um veredicto.', 'Es una recomendación, no un veredicto.'],
        'Age Rating': ['Classificação etária', 'Clasificación por edades'],
        'Always review the PKGBUILD before installing. You are trusting the package maintainer, not the original vendor.': [
            'Sempre revise o PKGBUILD antes de instalar. Você está confiando no mantenedor do pacote, não no fornecedor original.',
            'Revise siempre el PKGBUILD antes de instalar. Confía en el responsable del paquete, no en el proveedor original.'],
        'Apply': ['Aplicar', 'Aplicar'],
        'Apply (overwrite)': ['Aplicar (substituir)', 'Aplicar (sobrescribir)'],
        'Arch Linux News': ['Notícias do Arch Linux', 'Noticias de Arch Linux'],
        'Arch User Repository (AUR)': ['Repositório de usuários do Arch (AUR)', 'Repositorio de usuarios de Arch (AUR)'],
        'Authentication failed': ['Falha na autenticação', 'Falló la autenticación'],
        'Auto (all countries)': ['Automático (todos os países)', 'Automático (todos los países)'],
        'Browse by category': ['Explorar por categoria', 'Explorar por categoría'],
        'Cache cleaned': ['Cache limpo', 'Caché limpia'],
        'Cancelled': ['Cancelado', 'Cancelado'],
        'Category data is fetched from atlas-files — check your connection and try again.': [
            'As categorias vêm do atlas-files — verifique a conexão e tente novamente.',
            'Las categorías proceden de atlas-files — compruebe la conexión e inténtelo de nuevo.'],
        'Changed': ['Alterado', 'Cambiado'],
        'Changes are saved as per-user overrides (no root needed) and take effect the next time the app starts.': [
            'As alterações são salvas por usuário (sem privilégios administrativos) e entram em vigor na próxima inicialização do aplicativo.',
            'Los cambios se guardan por usuario (sin permisos de administrador) y surten efecto al reiniciar la aplicación.'],
        'Checking system health…': ['Verificando a saúde do sistema…', 'Comprobando el estado del sistema…'],
        'Community-packaged on Flathub - not verified as published by the app’s developer.': [
            'Empacotado pela comunidade no Flathub — não há confirmação de que o desenvolvedor o publicou.',
            'Empaquetado por la comunidad en Flathub — no se ha verificado que lo publique el desarrollador.'],
        'Copy this': ['Copiar isto', 'Copiar esto'],
        'Couldn’t load.': ['Não foi possível carregar.', 'No se pudo cargar.'],
        'Dependency problem': ['Problema com dependências', 'Problema con las dependencias'],
        'Discard': ['Descartar', 'Descartar'],
        'Discard .pacnew': ['Descartar .pacnew', 'Descartar .pacnew'],
        'Discover on the AUR': ['Descobrir no AUR', 'Descubrir en AUR'],
        'Distributed via Flathub - sandboxed and cross-distro.': [
            'Distribuído pelo Flathub — isolado e compatível com diversas distribuições.',
            'Distribuido por Flathub — aislado y compatible con varias distribuciones.'],
        'Download Size': ['Tamanho da transferência', 'Tamaño de la descarga'],
        'Downloads/Month': ['Transferências/mês', 'Descargas/mes'],
        'Each source is packaged independently - pick where to install from.': [
            'Cada fonte fornece um pacote independente — escolha de onde instalar.',
            'Cada origen proporciona un paquete independiente — elija desde dónde instalar.'],
        'Environment variables set for the app': ['Variáveis de ambiente definidas para o aplicativo', 'Variables de entorno definidas para la aplicación'],
        'Error loading disk usage data.': ['Erro ao carregar o uso de disco.', 'Error al cargar los datos de uso del disco.'],
        'Export': ['Exportar', 'Exportar'],
        'Fetching PKGBUILD…': ['Buscando PKGBUILD…', 'Obteniendo el PKGBUILD…'],
        'Finding config files…': ['Procurando arquivos de configuração…', 'Buscando archivos de configuración…'],
        'Flagged': ['Sinalizado', 'Señalado'],
        'Folders and paths the app can access': [
            'Pastas e caminhos que o aplicativo pode acessar',
            'Carpetas y rutas a las que puede acceder la aplicación'],
        'Form Factor': ['Formato', 'Factor de forma'],
        'From the AUR - community-submitted and not vetted by Arch. Atlas scans the PKGBUILD before building; review it.': [
            'Do AUR — enviado pela comunidade, sem revisão do Arch. O Atlas analisa o PKGBUILD antes de compilar; revise-o.',
            'De AUR — enviado por la comunidad, sin revisión de Arch. Atlas analiza el PKGBUILD antes de compilar; revíselo.'],
        'From the Snap Store (Canonical) - sandboxed.': [
            'Da Snap Store (Canonical) — isolado.',
            'De Snap Store (Canonical) — aislado.'],
        'From the official Arch repositories - built and signed by Arch maintainers.': [
            'Dos repositórios oficiais do Arch — compilado e assinado pelos mantenedores do Arch.',
            'De los repositorios oficiales de Arch — compilado y firmado por los responsables de Arch.'],
        'Heuristic only —': ['Apenas heurística —', 'Solo heurística —'],
        'Installed Size': ['Tamanho instalado', 'Tamaño instalado'],
        'Installed as a dependency of other packages.': [
            'Instalado como dependência de outros pacotes.',
            'Instalado como dependencia de otros paquetes.'],
        'Keyboard Shortcuts': ['Atalhos de teclado', 'Atajos de teclado'],
        'License ⓘ': ['Licença ⓘ', 'Licencia ⓘ'],
        'License:': ['Licença:', 'Licencia:'],
        'Loading Arch news…': ['Carregando notícias do Arch…', 'Cargando noticias de Arch…'],
        'Loading categories…': ['Carregando categorias…', 'Cargando categorías…'],
        'Loading extended properties...': ['Carregando propriedades adicionais...', 'Cargando propiedades adicionales...'],
        'Loading installed Flatpaks…': ['Carregando Flatpaks instalados…', 'Cargando Flatpaks instalados…'],
        'Loading pacman log…': ['Carregando registro do pacman…', 'Cargando el registro de pacman…'],
        'Loading…': ['Carregando…', 'Cargando…'],
        'Maintainer ⓘ': ['Mantenedor ⓘ', 'Responsable ⓘ'],
        'No data': ['Sem dados', 'Sin datos'],
        'No files match the filter.': ['Nenhum arquivo corresponde ao filtro.', 'Ningún archivo coincide con el filtro.'],
        'No further requirements (or not in the repos).': [
            'Nenhuma outra dependência (ou não constam nos repositórios).',
            'No hay más dependencias (o no figuran en los repositorios).'],
        'No matching commands': ['Nenhum comando correspondente', 'Ningún comando coincidente'],
        'No matching pacman.log entries.': ['Nenhuma entrada correspondente em pacman.log.', 'Ninguna entrada coincidente en pacman.log.'],
        'No packages found with disk usage information.': [
            'Nenhum pacote com informações de uso de disco encontrado.',
            'No se encontraron paquetes con información de uso del disco.'],
        'No packages here for the current type filter — try “All Types”.': [
            'Não há pacotes para o filtro de tipo atual — tente “Todos os tipos”.',
            'No hay paquetes para el filtro de tipo actual — pruebe “Todos los tipos”.'],
        'Not run': ['Não executado', 'Sin ejecutar'],
        'Nothing to review. These appear after an update ships a new version of a config you’ve edited.': [
            'Nada para revisar. Esses arquivos aparecem quando uma atualização traz uma nova versão de uma configuração editada.',
            'Nada que revisar. Estos archivos aparecen cuando una actualización incluye una versión nueva de una configuración modificada.'],
        'Open Mirror settings': ['Abrir configurações de espelhos', 'Abrir configuración de réplicas'],
        'Open pacdiff in a terminal': ['Abrir pacdiff no terminal', 'Abrir pacdiff en una terminal'],
        'Orphaned': ['Órfão', 'Huérfano'],
        'Out of Date': ['Desatualizado', 'Desactualizado'],
        'Own': ['Próprio', 'Propio'],
        'PGP signature / keyring problem': ['Problema de assinatura PGP ou chaveiro', 'Problema con la firma PGP o el llavero'],
        'PKGBUILD Audit Rules': ['Regras de auditoria do PKGBUILD', 'Reglas de auditoría del PKGBUILD'],
        'Package Breakdown': ['Detalhamento dos pacotes', 'Desglose de paquetes'],
        'Permissions aren\'t available for this app.': [
            'As permissões não estão disponíveis para este aplicativo.',
            'Los permisos no están disponibles para esta aplicación.'],
        'Popularity': ['Popularidade', 'Popularidad'],
        'Rebuild': ['Reconstruir', 'Reconstruir'],
        'Reputation ⓘ': ['Reputação ⓘ', 'Reputación ⓘ'],
        'Rescan': ['Analisar novamente', 'Analizar de nuevo'],
        'Retry scan': ['Tentar análise novamente', 'Reintentar el análisis'],
        'Review the diff, then': ['Revise as diferenças e depois', 'Revise las diferencias y luego'],
        'Run sample scan': ['Executar análise de amostra', 'Ejecutar análisis de muestra'],
        'Sample live AUR packages to surface noisy rules (firing too often) and stale rules (never firing).': [
            'Analise pacotes AUR atuais para identificar regras ruidosas (disparam demais) e obsoletas (nunca disparam).',
            'Analice paquetes AUR actuales para detectar reglas ruidosas (se activan demasiado) y obsoletas (nunca se activan).'],
        'See the raw log below for details.': ['Veja o registro bruto abaixo para detalhes.', 'Consulte el registro sin procesar para ver los detalles.'],
        'Services the app may communicate with over D-Bus': [
            'Serviços com os quais o aplicativo pode se comunicar via D-Bus',
            'Servicios con los que puede comunicarse la aplicación por D-Bus'],
        'Suggested for you': ['Sugeridos para você', 'Sugeridos para usted'],
        'Talk': ['Comunicação', 'Comunicación'],
        'The AUR package failed to build - see the log for the makepkg/compiler error.': [
            'Falha ao compilar o pacote AUR — veja no registro o erro do makepkg ou compilador.',
            'Falló la compilación del paquete AUR — consulte en el registro el error de makepkg o del compilador.'],
        'The archlinux.org feed couldn’t be reached. Check your connection and try again.': [
            'Não foi possível acessar as notícias do archlinux.org. Verifique a conexão e tente novamente.',
            'No se pudo acceder a las noticias de archlinux.org. Compruebe la conexión e inténtelo de nuevo.'],
        'The operation failed': ['A operação falhou', 'La operación falló'],
        'The root password was rejected. Try again and re-enter it.': [
            'A senha de administrador foi rejeitada. Tente digitá-la novamente.',
            'Se rechazó la contraseña de administrador. Introdúzcala de nuevo.'],
        'These are the sandbox permissions this app': [
            'Estas são as permissões do ambiente isolado que este aplicativo',
            'Estos son los permisos del entorno aislado que esta aplicación'],
        'This app is': ['Este aplicativo é', 'Esta aplicación es'],
        'This app uses a': ['Este aplicativo usa um', 'Esta aplicación usa un'],
        'This package is sourced from the': ['Este pacote vem de', 'Este paquete procede de'],
        'Toggle what': ['Escolha o que', 'Elija lo que'],
        'Total Managed Disk Usage': ['Uso total de disco dos pacotes gerenciados', 'Uso total del disco de los paquetes administrados'],
        'Two packages conflict and can’t be installed together (see the log).': [
            'Dois pacotes entram em conflito e não podem ser instalados juntos (veja o registro).',
            'Dos paquetes entran en conflicto y no se pueden instalar juntos (consulte el registro).'],
        'Update Available': ['Atualização disponível', 'Actualización disponible'],
        'Verified on Flathub - published by the app’s own developer.': [
            'Verificado no Flathub — publicado pelo próprio desenvolvedor.',
            'Verificado en Flathub — publicado por el propio desarrollador.'],
        'Your install queue is empty. Add packages with “＋ Queue” while you browse.': [
            'Sua fila de instalação está vazia. Adicione pacotes com “＋ Adicionar à fila” enquanto explora.',
            'La cola de instalación está vacía. Añada paquetes con “＋ Añadir a la cola” mientras explora.'],
        'access, not what it necessarily does. This is an advisory summary, not a safety guarantee.': [
            'pode acessar, não necessariamente o que faz. Este resumo é informativo, não uma garantia de segurança.',
            'puede acceder, no necesariamente lo que hace. Este resumen es informativo, no una garantía de seguridad.'],
        'binary': ['binário', 'binario'],
        'build': ['compilação', 'compilación'],
        'campaign': ['campanha', 'campaña'],
        'changed since you installed it': ['alterado desde a instalação', 'cambió desde la instalación'],
        'community-maintained': ['mantido pela comunidade', 'mantenido por la comunidad'],
        'debug': ['depuração', 'depuración'],
        'free / open-source license': ['licença livre/de código aberto', 'licencia libre/de código abierto'],
        'in a terminal. Atlas never auto-merges.': [
            'no terminal. O Atlas nunca mescla automaticamente.',
            'en una terminal. Atlas nunca combina automáticamente.'],
        'installs a prebuilt binary (fast, no compiling - trust the packager);': [
            'instala um binário pré-compilado (rápido, sem compilar — confie em quem o empacotou);',
            'instala un binario precompilado (rápido, sin compilar — confíe en quien lo empaquetó);'],
        'not a safety check': ['não é uma verificação de segurança', 'no es una comprobación de seguridad'],
        'not developer-verified': ['não verificado pelo desenvolvedor', 'no verificado por el desarrollador'],
        'official repos & Flatpak': ['repositórios oficiais e Flatpak', 'repositorios oficiales y Flatpak'],
        'orphaned (no current maintainer)': ['órfão (sem mantenedor atual)', 'huérfano (sin responsable actual)'],
        'orphaned (no maintainer)': ['órfão (sem mantenedor)', 'huérfano (sin responsable)'],
        'out of date': ['desatualizado', 'desactualizado'],
        'pacman log': ['registro do pacman', 'registro de pacman'],
        'proprietary license': ['licença proprietária', 'licencia privativa'],
        'reputation score': ['pontuação de reputação', 'puntuación de reputación'],
        'source': ['código-fonte', 'código fuente'],
        'to enable this.': ['para ativar este recurso.', 'para activar esta función.'],
        'upgrade': ['atualização', 'actualización'],
        'verified': ['verificado', 'verificado'],
        '← Back': ['← Voltar', '← Volver'],
        '↩ Resume': ['↩ Retomar', '↩ Reanudar'],
        '⚙ Manage permissions': ['⚙ Gerenciar permissões', '⚙ Administrar permisos'],
        '⚠ Installed as a dependency, but nothing requires it now — an orphan you can likely remove.': [
            '⚠ Instalado como dependência, mas nada mais depende dele — provavelmente pode removê-lo.',
            '⚠ Instalado como dependencia, pero ya nada lo necesita — probablemente pueda eliminarlo.'],
        '⚠ Maintainer changed since you installed:': [
            '⚠ O mantenedor mudou desde a instalação:', '⚠ El responsable cambió desde la instalación:'],
        '✓ Installed': ['✓ Instalado', '✓ Instalado'],
        '✓ Nothing to clean up — your system is tidy.': [
            '✓ Nada para limpar — seu sistema está organizado.',
            '✓ Nada que limpiar — el sistema está en orden.'],
        '✓ You installed this explicitly.': [
            '✓ Você instalou este pacote diretamente.', '✓ Usted instaló este paquete directamente.'],
        '📄 Review PKGBUILD →': ['📄 Revisar PKGBUILD →', '📄 Revisar PKGBUILD →'],
        'Atlas logo': ['Logotipo do Atlas', 'Logotipo de Atlas'],
        'Arch cockpit': ['Painel do Arch', 'Panel de Arch'],
        'Attention Center': ['Central de atenção', 'Centro de atención'],
        'AUR Community Package': ['Pacote da comunidade AUR', 'Paquete de la comunidad AUR'],
        'AUR community votes': ['Votos da comunidade AUR', 'Votos de la comunidad AUR'],
        'AUR popularity (recent install activity)': ['Popularidade no AUR (instalações recentes)', 'Popularidad en AUR (instalaciones recientes)'],
        'AUR packages are community-maintained': ['Os pacotes AUR são mantidos pela comunidade', 'Los paquetes AUR los mantiene la comunidad'],
        'Community-maintained · builds from source': ['Mantido pela comunidade · compilado a partir do código-fonte', 'Mantenido por la comunidad · compilado desde el código fuente'],
        'Community-maintained · debug build': ['Mantido pela comunidade · compilação para depuração', 'Mantenido por la comunidad · compilación de depuración'],
        'Community-maintained · prebuilt binary (no compiling)': ['Mantido pela comunidade · binário pré-compilado (sem compilação)', 'Mantenido por la comunidad · binario precompilado (sin compilar)'],
        'Official Arch repository': ['Repositório oficial do Arch', 'Repositorio oficial de Arch'],
        'Sandboxed · Canonical store': ['Isolado · loja da Canonical', 'Aislado · tienda de Canonical'],
        'Sandboxed · cross-distro': ['Isolado · várias distribuições', 'Aislado · varias distribuciones'],
        'Portable single file': ['Arquivo portátil independente', 'Archivo portátil independiente'],
        'Trusted': ['Confiável', 'De confianza'],
        'Read-only': ['Somente leitura', 'Solo lectura'],
        'Read on AUR': ['Ler no AUR', 'Leer en AUR'],
        'Refresh index': ['Atualizar índice', 'Actualizar el índice'],
        'Review & remove': ['Revisar e remover', 'Revisar y eliminar'],
        'Clean cache': ['Limpar cache', 'Limpiar caché'],
        'Risk': ['Risco', 'Riesgo'],
        'Removals': ['Remoções', 'Eliminaciones'],
        'Downgrades': ['Versões revertidas', 'Reversiones de versión'],
        'Installs': ['Instalações', 'Instalaciones'],
        'Orphan Cleanup': ['Limpeza de órfãos', 'Limpieza de huérfanos'],
        'No recent activity': ['Nenhuma atividade recente', 'No hay actividad reciente'],
        'No results for': ['Nenhum resultado para', 'Ningún resultado para'],
        'Source': ['Origem', 'Origen'],
        'Suggested': ['Sugeridos', 'Sugeridos'],
        'Unknown Developer': ['Desenvolvedor desconhecido', 'Desarrollador desconocido'],
        'Unknown Publisher': ['Publicador desconhecido', 'Editor desconocido'],
        'No maintainer': ['Sem mantenedor', 'Sin responsable'],
        'Session bus': ['Barramento da sessão', 'Bus de sesión'],
        'System bus': ['Barramento do sistema', 'Bus del sistema'],
        'Folders the app can access': ['Pastas que o aplicativo pode acessar', 'Carpetas a las que puede acceder la aplicación'],
        'Environment variables set for the app': ['Variáveis de ambiente do aplicativo', 'Variables de entorno de la aplicación'],
        'Updated — effective next launch': ['Atualizado — entra em vigor na próxima inicialização', 'Actualizado — surte efecto en el próximo inicio'],
        'Reset to defaults': ['Restaurar padrões', 'Restablecer valores predeterminados'],
        'Select multiple packages': ['Selecionar vários pacotes', 'Seleccionar varios paquetes'],
        'No files match the filter.': ['Nenhum arquivo corresponde ao filtro.', 'Ningún archivo coincide con el filtro.'],
        'Permission editing is only available for installed Flatpaks': [
            'A edição de permissões só está disponível para Flatpaks instalados',
            'La edición de permisos solo está disponible para Flatpaks instalados'],
        'The developer has': ['O desenvolvedor', 'El desarrollador'],
        'This AUR package\'s maintainer has': ['O mantenedor deste pacote AUR', 'El responsable de este paquete AUR'],
        'AUR with warnings': ['AUR com avisos', 'AUR con advertencias'],
        'Orphaned (no maintainer)': ['Órfão (sem mantenedor)', 'Huérfano (sin responsable)'],
        'out of date': ['desatualizado', 'desactualizado'],
        'pacman log': ['registro do pacman', 'registro de pacman'],
        'Current installed': ['Instalado atualmente', 'Instalado actualmente'],
        'File conflict': ['Conflito de arquivos', 'Conflicto de archivos'],
        'Package conflict': ['Conflito de pacotes', 'Conflicto de paquetes'],
        'Download failed': ['Falha na transferência', 'Falló la descarga'],
        'Build failed': ['Falha na compilação', 'Falló la compilación'],
        'PKGBUILD': ['PKGBUILD', 'PKGBUILD'],
        'Error': ['Erro', 'Error'],
        'Failed': ['Falhou', 'Falló'],
        'Success': ['Concluído', 'Completado'],
        'Copy the equivalent terminal command': ['Copiar o comando equivalente para o terminal', 'Copiar el comando equivalente de terminal'],
        'Nothing to clean': ['Nada para limpar', 'Nada que limpiar'],
        'Mirror list regenerated via': ['Lista de espelhos atualizada por', 'Lista de réplicas actualizada mediante'],
        'Orphaned package': ['Pacote órfão', 'Paquete huérfano'],
        'This AUR package currently has no maintainer.': ['Este pacote AUR não tem mantenedor atualmente.', 'Este paquete AUR no tiene responsable actualmente.'],
        'Maintainer changed': ['Mantenedor alterado', 'Cambió el responsable'],
        'Flagged out of date': ['Marcado como desatualizado', 'Marcado como desactualizado'],
        'The AUR community has flagged this package out of date.': [
            'A comunidade AUR marcou este pacote como desatualizado.',
            'La comunidad AUR marcó este paquete como desactualizado.'],
        'Community-maintained (AUR)': ['Mantido pela comunidade (AUR)', 'Mantenido por la comunidad (AUR)'],
        'AUR packages are user-submitted and not vetted by Arch. Atlas scans the PKGBUILD before building.': [
            'Os pacotes AUR são enviados por usuários e não são revisados pelo Arch. O Atlas analisa o PKGBUILD antes de compilar.',
            'Los paquetes AUR los envían usuarios y Arch no los revisa. Atlas analiza el PKGBUILD antes de compilar.'],
        'Potentially unsafe permissions': ['Permissões potencialmente perigosas', 'Permisos potencialmente peligrosos'],
        'This app requests broad access (filesystem, devices, or session bus). Review the permissions below.': [
            'Este aplicativo solicita amplo acesso (sistema de arquivos, dispositivos ou barramento da sessão). Revise as permissões abaixo.',
            'Esta aplicación solicita acceso amplio (sistema de archivos, dispositivos o bus de sesión). Revise los permisos siguientes.'],
        'Some sensitive permissions': ['Algumas permissões sensíveis', 'Algunos permisos sensibles'],
        'This app requests a few sensitive permissions. Review them below.': [
            'Este aplicativo solicita algumas permissões sensíveis. Revise-as abaixo.',
            'Esta aplicación solicita algunos permisos sensibles. Revíselos a continuación.'],
        'Proprietary': ['Proprietário', 'Privativo'],
        'This app uses a proprietary (non-free) license.': ['Este aplicativo usa uma licença proprietária (não livre).', 'Esta aplicación utiliza una licencia privativa (no libre).'],
        'Unverified on Flathub': ['Não verificado no Flathub', 'Sin verificar en Flathub'],
        'Not published by the original developer (community-packaged).': [
            'Não publicado pelo desenvolvedor original (empacotado pela comunidade).',
            'No publicado por el desarrollador original (empaquetado por la comunidad).'],
        'Rolling back a version': ['Revertendo uma versão', 'Volviendo a una versión anterior'],
        'Downgrading can reintroduce bugs or security issues that the newer version fixed.': [
            'Reverter uma versão pode reintroduzir erros ou falhas de segurança corrigidos na versão mais recente.',
            'Volver a una versión anterior puede reintroducir errores o problemas de seguridad corregidos en la nueva versión.'],
        'Couldn’t determine when the package databases were last synced.': [
            'Não foi possível determinar quando as bases de dados de pacotes foram sincronizadas.',
            'No se pudo determinar cuándo se sincronizaron las bases de datos de paquetes.'],
        'Install reflector to regenerate the mirror list from Atlas.': [
            'Instale o reflector para atualizar a lista de espelhos pelo Atlas.',
            'Instale reflector para actualizar la lista de réplicas desde Atlas.'],
        'A database lock (/var/lib/pacman/db.lck) is present — a package operation may be running, or a previous one was interrupted.': [
            'Existe um bloqueio na base de dados (/var/lib/pacman/db.lck) — uma operação pode estar em andamento ou ter sido interrompida.',
            'Hay un bloqueo en la base de datos (/var/lib/pacman/db.lck) — es posible que haya una operación en curso o que otra se interrumpiera.'],
        'Remove stale lock': ['Remover bloqueio antigo', 'Eliminar bloqueo obsoleto'],
        'Atlas refuses to remove it while a pacman process is actually running, so this is safe when nothing is in progress.': [
            'O Atlas não removerá o bloqueio enquanto o pacman estiver em execução, portanto a remoção é segura quando não há operação em andamento.',
            'Atlas no eliminará el bloqueo mientras pacman esté en ejecución, por lo que es seguro hacerlo cuando no haya operaciones en curso.'],
        'No stale database lock.': ['Nenhum bloqueio antigo na base de dados.', 'No hay bloqueos obsoletos en la base de datos.'],
        'Refresh with: sudo pacman -Sy archlinux-keyring && sudo pacman-key --populate archlinux': [
            'Atualize com: sudo pacman -Sy archlinux-keyring && sudo pacman-key --populate archlinux',
            'Actualice con: sudo pacman -Sy archlinux-keyring && sudo pacman-key --populate archlinux'],
        'Atlas downloads aur.archlinux.org/packages.gz and caches the package names locally.': [
            'O Atlas baixa aur.archlinux.org/packages.gz e armazena os nomes dos pacotes localmente.',
            'Atlas descarga aur.archlinux.org/packages.gz y almacena los nombres de los paquetes localmente.'],
        'Couldn’t check for .pacnew/.pacsave files.': [
            'Não foi possível verificar os arquivos .pacnew/.pacsave.',
            'No se pudieron comprobar los archivos .pacnew/.pacsave.'],
        'Review files': ['Revisar arquivos', 'Revisar archivos'],
        'No .pacnew/.pacsave files to review.': [
            'Não há arquivos .pacnew/.pacsave para revisar.',
            'No hay archivos .pacnew/.pacsave que revisar.'],
        'Couldn’t determine orphan packages.': ['Não foi possível identificar pacotes órfãos.', 'No se pudieron identificar los paquetes huérfanos.'],
        'Package cache size is unavailable.': ['O tamanho do cache de pacotes está indisponível.', 'El tamaño de la caché de paquetes no está disponible.'],
        'Remove Flatpak runtimes and extensions that no installed app uses.': [
            'Remover ambientes de execução e extensões Flatpak não usados por aplicativos instalados.',
            'Eliminar entornos de ejecución y extensiones Flatpak que no utilice ninguna aplicación instalada.'],
        'Install devtools to build AUR packages in an isolated clean chroot.': [
            'Instale o devtools para compilar pacotes AUR em um chroot limpo e isolado.',
            'Instale devtools para compilar paquetes AUR en un chroot limpio y aislado.'],
        'AUR packages build in an isolated clean chroot.': [
            'Os pacotes AUR são compilados em um chroot limpo e isolado.',
            'Los paquetes AUR se compilan en un chroot limpio y aislado.'],
        'Available but off — enable it in Settings for safer AUR builds.': [
            'Disponível, mas desativado — ative nas configurações para compilar pacotes AUR com mais segurança.',
            'Disponible, pero desactivado — actívelo en la configuración para compilar paquetes AUR con más seguridad.'],
        'The last scan did not return results. The AUR may be unreachable.': [
            'A última análise não retornou resultados. O AUR pode estar indisponível.',
            'El último análisis no devolvió resultados. AUR puede estar inaccesible.'],
        'Healthy': ['Saudável', 'Correcto'],
        'Noisy rules': ['Regras ruidosas', 'Reglas ruidosas'],
        'Noisy rules:': ['Regras ruidosas:', 'Reglas ruidosas:'],
        'The operation failed.': ['A operação falhou.', 'La operación falló.'],
        'Failed to communicate with backend:': ['Falha na comunicação com o serviço:', 'Falló la comunicación con el servicio:'],
        'A package operation is running (pacman is active) — do not remove the lock.': [
            'Uma operação está em andamento (pacman ativo) — não remova o bloqueio.',
            'Hay una operación en curso (pacman activo) — no elimine el bloqueo.'],
        'AUR support is not available.': ['O suporte ao AUR está indisponível.', 'El soporte de AUR no está disponible.'],
        'pacman cache directory not found': ['Diretório de cache do pacman não encontrado', 'No se encontró el directorio de caché de pacman'],
        'flatpak is not installed': ['O flatpak não está instalado', 'flatpak no está instalado'],
        'Unknown .pacnew file': ['Arquivo .pacnew desconhecido', 'Archivo .pacnew desconocido'],
        'No supported terminal emulator found — run "sudo pacdiff" manually.': [
            'Nenhum emulador de terminal compatível encontrado — execute "sudo pacdiff" manualmente.',
            'No se encontró un emulador de terminal compatible — ejecute "sudo pacdiff" manualmente.'],
        'Not a .pacnew/.pacsave file': ['Não é um arquivo .pacnew/.pacsave', 'No es un archivo .pacnew/.pacsave'],
        'Unknown .pacnew file — refresh and try again.': [
            'Arquivo .pacnew desconhecido — atualize e tente novamente.',
            'Archivo .pacnew desconocido — actualice e inténtelo de nuevo.'],
        'No mirrorlist to back up': ['Não há lista de espelhos para copiar', 'No hay lista de réplicas para copiar'],
        'No backup found — it may have been cleaned up.': [
            'Nenhuma cópia de segurança encontrada — ela pode ter sido apagada.',
            'No se encontró ninguna copia de seguridad — puede que se haya eliminado.'],
        'No mirror tool found — install "reflector" (or rate-mirrors).': [
            'Ferramenta de espelhos não encontrada — instale "reflector" (ou rate-mirrors).',
            'No se encontró una herramienta de réplicas — instale "reflector" (o rate-mirrors).'],
        'Not a Flatpak package': ['Não é um pacote Flatpak', 'No es un paquete Flatpak'],
        'Could not apply the permission change': ['Não foi possível aplicar a alteração de permissão', 'No se pudo aplicar el cambio de permisos'],
        'Could not apply the filesystem change': ['Não foi possível aplicar a alteração no sistema de arquivos', 'No se pudo aplicar el cambio del sistema de archivos'],
        'Could not apply the bus change': ['Não foi possível aplicar a alteração no barramento', 'No se pudo aplicar el cambio del bus'],
        'Could not apply the variable change': ['Não foi possível aplicar a alteração da variável', 'No se pudo aplicar el cambio de la variable'],
        'Could not reset permissions': ['Não foi possível restaurar as permissões', 'No se pudieron restablecer los permisos'],
        'No valid packages specified for uninstall': [
            'Nenhum pacote válido informado para desinstalação',
            'No se indicaron paquetes válidos para desinstalar'],
        'No valid packages specified for install': [
            'Nenhum pacote válido informado para instalação',
            'No se indicaron paquetes válidos para instalar'],
        'Could not clear the activity log': [
            'Não foi possível limpar o histórico de atividades',
            'No se pudo borrar el historial de actividad'],
        'Unknown package id:': ['Identificador de pacote desconhecido:', 'Identificador de paquete desconocido:'],
        'Unknown category:': ['Categoria desconhecida:', 'Categoría desconocida:'],
        'Unknown AUR bucket:': ['Grupo AUR desconhecido:', 'Grupo AUR desconocido:'],
        'Size estimate unavailable.': ['Estimativa de tamanho indisponível.', 'No se dispone de una estimación del tamaño.'],
        'Dependencies shown are direct requirements; pacman resolves the full set at install time.': [
            'As dependências exibidas são diretas; o pacman resolve o conjunto completo durante a instalação.',
            'Las dependencias mostradas son directas; pacman resuelve el conjunto completo al instalar.'],
        'AUR packages are built from source — download/install size isn\'t known until the build runs.': [
            'Os pacotes AUR são compilados a partir do código-fonte — o tamanho da transferência ou instalação só será conhecido durante a compilação.',
            'Los paquetes AUR se compilan desde el código fuente — el tamaño de descarga o instalación solo se conoce durante la compilación.'],
        'Dependencies are the PKGBUILD\'s direct requires; the full set is resolved at build time.': [
            'Estas são dependências diretas do PKGBUILD; o conjunto completo é resolvido durante a compilação.',
            'Estas son dependencias directas del PKGBUILD; el conjunto completo se resuelve al compilar.'],
        'Flatpak permissions can be adjusted after install on the Permissions page.': [
            'As permissões Flatpak podem ser alteradas após a instalação na página Permissões.',
            'Los permisos de Flatpak pueden ajustarse tras la instalación en la página Permisos.'],
        'Couldn\'t gather full details for this package; proceed with care.': [
            'Não foi possível obter todos os detalhes deste pacote; prossiga com cautela.',
            'No se pudieron obtener todos los detalles de este paquete; proceda con cautela.'],
        'Community votes': ['Votos da comunidade', 'Votos de la comunidad'],
        'Package age': ['Idade do pacote', 'Antigüedad del paquete'],
        'Maintainer stability': ['Estabilidade do mantenedor', 'Estabilidad del responsable'],
        'present': ['presente', 'presente'],
        'orphaned': ['órfão', 'huérfano'],
        'changed recently': ['mudou recentemente', 'cambió recientemente'],
        'stable': ['estável', 'estable'],
        'unknown': ['desconhecido', 'desconocido'],
        'Network access': ['Acesso à rede', 'Acceso a la red'],
        'Has full network access': ['Tem acesso completo à rede', 'Tiene acceso completo a la red'],
        'Legacy windowing (X11)': ['Sistema de janelas antigo (X11)', 'Sistema de ventanas antiguo (X11)'],
        'Legacy windowing (X11 fallback)': ['Sistema de janelas antigo (X11 alternativo)', 'Sistema de ventanas antiguo (X11 alternativo)'],
        'Wayland windowing': ['Sistema de janelas Wayland', 'Sistema de ventanas Wayland'],
        'Uses X11, which is not isolated from other windows': [
            'Usa X11, que não é isolado de outras janelas', 'Usa X11, que no está aislado de otras ventanas'],
        'Falls back to X11, which is not isolated': [
            'Usa X11 como alternativa, que não é isolado', 'Usa X11 como alternativa, que no está aislado'],
        'Uses the sandboxed Wayland display server': [
            'Usa o servidor de exibição Wayland isolado', 'Usa el servidor de pantalla Wayland aislado'],
        'Audio & microphone': ['Áudio e microfone', 'Audio y micrófono'],
        'Can play audio and listen via the microphone': [
            'Pode reproduzir áudio e ouvir pelo microfone', 'Puede reproducir audio y escuchar por el micrófono'],
        'Full session bus access': ['Acesso completo ao barramento da sessão', 'Acceso completo al bus de sesión'],
        'Full system bus access': ['Acesso completo ao barramento do sistema', 'Acceso completo al bus del sistema'],
        'Unrestricted access to the session D-Bus': ['Acesso irrestrito ao D-Bus da sessão', 'Acceso sin restricciones al D-Bus de sesión'],
        'Unrestricted access to the system D-Bus': ['Acesso irrestrito ao D-Bus do sistema', 'Acceso sin restricciones al D-Bus del sistema'],
        'SSH agent': ['Agente SSH', 'Agente SSH'],
        'Can use your SSH authentication agent': ['Pode usar seu agente de autenticação SSH', 'Puede usar su agente de autenticación SSH'],
        'Printing': ['Impressão', 'Impresión'],
        'Can talk to the printing system': ['Pode comunicar-se com o sistema de impressão', 'Puede comunicarse con el sistema de impresión'],
        'GPG agent': ['Agente GPG', 'Agente GPG'],
        'Can use your GPG agent': ['Pode usar seu agente GPG', 'Puede usar su agente GPG'],
        'All devices': ['Todos os dispositivos', 'Todos los dispositivos'],
        'Can access all devices, including webcams and controllers': [
            'Pode acessar todos os dispositivos, inclusive webcams e controles',
            'Puede acceder a todos los dispositivos, incluidas cámaras y mandos'],
        'GPU acceleration': ['Aceleração por GPU', 'Aceleración por GPU'],
        'Can use hardware GPU acceleration': ['Pode usar aceleração por GPU', 'Puede usar aceleración por GPU'],
        'Input devices': ['Dispositivos de entrada', 'Dispositivos de entrada'],
        'Can access input devices (gamepads, etc.)': ['Pode acessar dispositivos de entrada (controles etc.)', 'Puede acceder a dispositivos de entrada (mandos, etc.)'],
        'Virtualization (KVM)': ['Virtualização (KVM)', 'Virtualización (KVM)'],
        'Can use hardware virtualization': ['Pode usar virtualização por hardware', 'Puede usar virtualización por hardware'],
        'Shared memory': ['Memória compartilhada', 'Memoria compartida'],
        'Can use shared memory with the host': ['Pode usar memória compartilhada com o sistema', 'Puede usar memoria compartida con el sistema'],
        'Uses non-portal services': ['Usa serviços fora dos portais', 'Usa servicios fuera de los portales'],
        'Can talk to D-Bus services outside the sandbox': ['Pode comunicar-se com serviços D-Bus fora do ambiente isolado', 'Puede comunicarse con servicios D-Bus fuera del entorno aislado'],
        'Proprietary code': ['Código proprietário', 'Código privativo'],
        "Source isn't public, so it can't be independently audited": [
            'O código-fonte não é público, portanto não pode ser auditado independentemente',
            'El código fuente no es público, por lo que no se puede auditar de forma independiente'],
        'Potentially unsafe': ['Potencialmente inseguro', 'Potencialmente inseguro'],
        'Limited sandbox': ['Isolamento limitado', 'Aislamiento limitado'],
        'Sandboxed': ['Isolado', 'Aislado'],
        'All system files': ['Todos os arquivos do sistema', 'Todos los archivos del sistema'],
        'Can read and write files across the whole system': ['Pode ler e alterar arquivos em todo o sistema', 'Puede leer y modificar archivos de todo el sistema'],
        'Home folder access': ['Acesso à pasta pessoal', 'Acceso a la carpeta personal'],
        'Can read and write all data in your home folder': ['Pode ler e alterar todos os dados da pasta pessoal', 'Puede leer y modificar todos los datos de la carpeta personal'],
        'Can read and write this user folder': ['Pode ler e alterar esta pasta de usuário', 'Puede leer y modificar esta carpeta de usuario'],
        'Can read and write all data in this path': ['Pode ler e alterar todos os dados deste caminho', 'Puede leer y modificar todos los datos de esta ruta'],
        'Filesystem access outside the sandbox': ['Acesso ao sistema de arquivos fora do ambiente isolado', 'Acceso al sistema de archivos fuera del entorno aislado'],
        'Access to a host socket': ['Acesso a um socket do sistema', 'Acceso a un socket del sistema'],
        'Access to a host device': ['Acesso a um dispositivo do sistema', 'Acceso a un dispositivo del sistema'],
        'Share': ['Compartilhamento', 'Compartir'],
        'Subsystems shared with the host system': ['Subsistemas compartilhados com o sistema', 'Subsistemas compartidos con el sistema'],
        'Socket': ['Socket', 'Socket'],
        'Well-known sockets available in the sandbox': ['Sockets conhecidos disponíveis no ambiente isolado', 'Sockets conocidos disponibles en el entorno aislado'],
        'Device': ['Dispositivo', 'Dispositivo'],
        'Devices available in the sandbox': ['Dispositivos disponíveis no ambiente isolado', 'Dispositivos disponibles en el entorno aislado'],
        'Features': ['Recursos', 'Funciones'],
        'Extra sandbox features': ['Recursos adicionais do ambiente isolado', 'Funciones adicionales del entorno aislado'],
        'Network': ['Rede', 'Red'],
        'Can access the network / internet': ['Pode acessar a rede ou a Internet', 'Puede acceder a la red o a Internet'],
        'Inter-process communication': ['Comunicação entre processos', 'Comunicación entre procesos'],
        'Can share IPC (e.g. X11 SHM) with the host': ['Pode compartilhar IPC (ex.: X11 SHM) com o sistema', 'Puede compartir IPC (p. ej., X11 SHM) con el sistema'],
        'X11 windowing system': ['Sistema de janelas X11', 'Sistema de ventanas X11'],
        'Wayland windowing system': ['Sistema de janelas Wayland', 'Sistema de ventanas Wayland'],
        'Fallback to X11': ['Usar X11 como alternativa', 'Usar X11 como alternativa'],
        'PulseAudio sound server': ['Servidor de áudio PulseAudio', 'Servidor de audio PulseAudio'],
        'D-Bus session bus': ['Barramento D-Bus da sessão', 'Bus D-Bus de sesión'],
        'D-Bus system bus': ['Barramento D-Bus do sistema', 'Bus D-Bus del sistema'],
        'Secure Shell agent': ['Agente de SSH', 'Agente SSH'],
        'Smart cards': ['Cartões inteligentes', 'Tarjetas inteligentes'],
        'Printing system': ['Sistema de impressão', 'Sistema de impresión'],
        'Inherit Wayland socket': ['Herdar socket Wayland', 'Heredar socket Wayland'],
        'USB devices': ['Dispositivos USB', 'Dispositivos USB'],
        'Development syscalls': ['Chamadas de sistema de desenvolvimento', 'Llamadas al sistema de desarrollo'],
        'Multiarch': ['Várias arquiteturas', 'Varias arquitecturas'],
        'Bluetooth': ['Bluetooth', 'Bluetooth'],
        'CAN bus': ['Barramento CAN', 'Bus CAN'],
        'Per-app /dev/shm': ['Área /dev/shm por aplicativo', 'Área /dev/shm por aplicación'],
        'Hardware-accelerated graphics': ['Gráficos acelerados por hardware', 'Gráficos acelerados por hardware'],
        'Gamepads, joysticks, etc.': ['Controles, joysticks etc.', 'Mandos, joysticks, etc.'],
        'Can access USB devices': ['Pode acessar dispositivos USB', 'Puede acceder a dispositivos USB'],
        'Can run binaries of other architectures': ['Pode executar binários de outras arquiteturas', 'Puede ejecutar binarios de otras arquitecturas'],
        'Can use Bluetooth': ['Pode usar Bluetooth', 'Puede usar Bluetooth'],
        'Can use the CAN bus': ['Pode usar o barramento CAN', 'Puede usar el bus CAN'],
        'Uses an isolated /dev/shm': ['Usa uma área /dev/shm isolada', 'Usa un área /dev/shm aislada'],
        'All system libraries & executables': ['Todas as bibliotecas e executáveis do sistema', 'Todas las bibliotecas y ejecutables del sistema'],
        'All system configuration': ['Todas as configurações do sistema', 'Toda la configuración del sistema'],
        'All user files': ['Todos os arquivos do usuário', 'Todos los archivos del usuario'],
        'Documents': ['Documentos', 'Documentos'],
        'Pictures': ['Imagens', 'Imágenes'],
        'Videos': ['Vídeos', 'Vídeos'],
        'Public share': ['Compartilhamento público', 'Carpeta pública'],
        'Templates': ['Modelos', 'Plantillas'],
        'Config': ['Configuração', 'Configuración'],
        'Data': ['Dados', 'Datos'],
        'Runtime': ['Ambiente de execução', 'Entorno de ejecución'],
        'All devices (webcam, etc.)': ['Todos os dispositivos (webcam etc.)', 'Todos los dispositivos (cámara, etc.)'],
        'Home folder': ['Pasta pessoal', 'Carpeta personal'],
        'Can send and receive data over the internet.': ['Pode enviar e receber dados pela Internet.', 'Puede enviar y recibir datos por Internet.'],
        'X11 is not isolated — other apps could read its input or capture its window.': [
            'X11 não é isolado — outros aplicativos podem ler entradas ou capturar a janela.',
            'X11 no está aislado — otras aplicaciones podrían leer entradas o capturar la ventana.'],
        'Uses the sandboxed Wayland display server (preferred over X11).': [
            'Usa o servidor de exibição Wayland isolado (preferível ao X11).',
            'Usa el servidor de pantalla Wayland aislado (preferible a X11).'],
        'Can play audio and record from the microphone.': ['Pode reproduzir áudio e gravar com o microfone.', 'Puede reproducir audio y grabar con el micrófono.'],
        'Can read and write all files in your home folder.': [
            'Pode ler e alterar todos os arquivos da pasta pessoal.',
            'Puede leer y modificar todos los archivos de la carpeta personal.'],
        'Can read and write all files on the system.': [
            'Pode ler e alterar todos os arquivos do sistema.',
            'Puede leer y modificar todos los archivos del sistema.'],
        'Unknown': ['Desconhecido', 'Desconocido'],
        'Requires': ['Obriga', 'Requiere'],
        'Build': ['Compilação', 'Compilación'],
        'Provides': ['Fornece', 'Proporciona'],
        'Conflicts': ['Conflitos', 'Conflictos'],
        'Replaces': ['Substitui', 'Sustituye'],
        'Required by': ['Exigido por', 'Necesario para'],
        'Browse apps': ['Explorar aplicativos', 'Explorar aplicaciones'],
        'Read/write': ['Leitura e gravação', 'Lectura y escritura'],
        'custom path': ['caminho personalizado', 'ruta personalizada'],
        'Add path': ['Adicionar caminho', 'Añadir ruta'],
        'No names granted.': ['Nenhum nome autorizado.', 'No se autorizó ningún nombre.'],
        'No variables set.': ['Nenhuma variável definida.', 'No se definió ninguna variable.'],
        'Manage permissions': ['Gerenciar permissões', 'Administrar permisos'],
        'No description available for this package.': [
            'Não há descrição disponível para este pacote.',
            'No hay descripción disponible para este paquete.'],
        'Nothing matched your search. Check the spelling, try a different term, or widen the type filter.': [
            'Nenhum resultado para sua busca. Verifique a grafia, tente outro termo ou amplie o filtro de tipo.',
            'Nada coincidió con su búsqueda. Compruebe la ortografía, pruebe otro término o amplíe el filtro de tipo.'],
        'Installed as a dependency of': ['Instalado como dependência de', 'Instalado como dependencia de'],
        'Installed as a dependency; now only an optional dependency of': [
            'Instalado como dependência; agora é apenas uma dependência opcional de',
            'Instalado como dependencia; ahora solo es una dependencia opcional de'],
        'AUR builds:': ['Compilações AUR:', 'Compilaciones AUR:'],
        'builds the latest commit (newest, can be unstable); the plain name builds the released source.': [
            'compila o commit mais recente (pode ser instável); o nome simples compila a versão publicada.',
            'compila la última revisión (puede ser inestable); el nombre simple compila la versión publicada.'],
        'Open-source license.': ['Licença de código aberto.', 'Licencia de código abierto.'],
        'Proprietary license.': ['Licença proprietária.', 'Licencia privativa.'],
        'Can talk to the CUPS printing service': ['Pode comunicar-se com o serviço de impressão CUPS', 'Puede comunicarse con el servicio de impresión CUPS'],
        'Not isolated — other apps can read input or capture its window': [
            'Não isolado — outros aplicativos podem ler entradas ou capturar a janela',
            'No aislado — otras aplicaciones pueden leer entradas o capturar la ventana'],
        'The sandboxed display server (preferred)': [
            'Servidor de exibição isolado (recomendado)', 'Servidor de pantalla aislado (recomendado)'],
        'Can play audio and record from the microphone': [
            'Pode reproduzir áudio e gravar com o microfone',
            'Puede reproducir audio y grabar con el micrófono'],
        'Full, unfiltered access to the session bus': [
            'Acesso irrestrito ao barramento da sessão', 'Acceso sin restricciones al bus de sesión'],
        'Full, unfiltered access to the system bus': [
            'Acesso irrestrito ao barramento do sistema', 'Acceso sin restricciones al bus del sistema'],
        'Can access smart cards': ['Pode acessar cartões inteligentes', 'Puede acceder a tarjetas inteligentes'],
        'Inherits the parent process Wayland socket': [
            'Herda o socket Wayland do processo principal', 'Hereda el socket Wayland del proceso principal'],
        'All devices, including webcams': ['Todos os dispositivos, inclusive webcams', 'Todos los dispositivos, incluidas cámaras'],
        'Shared memory with the host': ['Memória compartilhada com o sistema', 'Memoria compartida con el sistema'],
        'ptrace/perf — used by debuggers': ['ptrace/perf — usados por depuradores', 'ptrace/perf — utilizados por depuradores'],
        'into one number:': ['em uma única pontuação:', 'en una sola puntuación:'],
        "Atlas's": ['O Atlas', 'Atlas'],
        'combines the AUR signals you\'d otherwise weigh by hand': [
            'combina os sinais do AUR que você avaliaria manualmente',
            'combina los indicios de AUR que evaluaría manualmente'],
        '. A high score means the package has the reputation signals trusted packages usually have, not that its PKGBUILD is safe. Always review it.': [
            '. Uma pontuação alta indica sinais de reputação comuns a pacotes confiáveis, não que o PKGBUILD seja seguro. Sempre revise-o.',
            '. Una puntuación alta indica señales de reputación comunes a paquetes fiables, no que el PKGBUILD sea seguro. Revíselo siempre.'],
        'A package changing hands is common and usually fine, but it\'s worth a glance before you update — the new maintainer controls what gets built and run.': [
            'A mudança de mantenedor é comum, mas convém revisar o pacote antes da atualização — o novo mantenedor controla o que será compilado e executado.',
            'Un cambio de responsable es común, pero conviene revisar el paquete antes de actualizar — el nuevo responsable controla qué se compila y ejecuta.'],
        'This .pacnew is the stock mirror list with every server commented out. Discard it, or get fresh servers from Mirror settings first.': [
            'Este .pacnew é a lista padrão de espelhos, com todos os servidores comentados. Descarte-o ou atualize os espelhos nas configurações primeiro.',
            'Este .pacnew es la lista predeterminada de réplicas, con todos los servidores comentados. Descártelo o actualice las réplicas en la configuración antes.'],
        'Copy path': ['Copiar caminho', 'Copiar ruta'],
        'Apply this .pacnew?': ['Aplicar este .pacnew?', '¿Aplicar este .pacnew?'],
        'Discard this .pacnew?': ['Descartar este .pacnew?', '¿Descartar este .pacnew?'],
        'This is a system-critical file — review the diff first if you’re unsure.': [
            'Este arquivo é essencial para o sistema — revise as diferenças se tiver dúvidas.',
            'Este archivo es esencial para el sistema — revise las diferencias si tiene dudas.'],
        'to keep your config or': ['para manter sua configuração ou', 'para conservar su configuración o'],
        'to take the new default. For a line-by-line merge, open': [
            'para usar o novo padrão. Para mesclar linha a linha, abra',
            'para usar el nuevo valor predeterminado. Para combinar línea por línea, abra'],
        'in a terminal. Atlas never auto-merges.': [
            'no terminal. O Atlas nunca mescla automaticamente.',
            'en una terminal. Atlas nunca combina automáticamente.'],
        ', or reinstall everything from it (handy for migrating or after a reinstall).': [
            ', ou reinstalar tudo a partir dela (útil ao migrar ou reinstalar o sistema).',
            ', o reinstalar todo desde ella (útil para migrar o reinstalar el sistema).'],
        'Not available on this system. Install the': [
            'Indisponível neste sistema. Instale o pacote', 'No disponible en este sistema. Instale el paquete'],
        'package to enable the tray.': [
            'para ativar a bandeja.', 'para activar la bandeja.'],
        'Isolates the': ['Isola a', 'Aísla la'],
        'build': ['compilação', 'compilación'],
        'so a build script can\'t touch your': [
            'para que o script de compilação não acesse seu', 'para que un script de compilación no acceda a su'],
        '/system, and enforces clean dependencies. The first build downloads a ~1 GB base chroot (reused afterward).': [
            '/sistema e impõe dependências limpas. A primeira compilação baixa um chroot base de ~1 GB (reutilizado depois).',
            '/sistema e impone dependencias limpias. La primera compilación descarga un chroot base de ~1 GB (se reutiliza después).'],
        '— the result is still installed with pacman. Falls back to the normal build if the chroot fails.': [
            '— o resultado ainda será instalado com o pacman. Se o chroot falhar, será usada a compilação normal.',
            '— el resultado se instala igualmente con pacman. Si falla el chroot, se usa la compilación normal.'],
        'Install the': ['Instale o', 'Instale el'],
        'package to enable this (provides': ['para ativar este recurso (fornece', 'para activar esta función (proporciona'],
        'Rebuild': ['Reconstruir', 'Reconstruir'],
        'with the fastest mirrors': ['com os espelhos mais rápidos', 'con las réplicas más rápidas'],
        'Takes up to a minute.': ['Pode levar até um minuto.', 'Puede tardar hasta un minuto.'],
        'Install': ['Instalar', 'Instalar'],
        'reflector': ['reflector', 'reflector'],
        'to enable this.': ['para ativar este recurso.', 'para activar esta función.'],
        '0 selected': ['0 selecionados', '0 seleccionados'],
        'INSTALL': ['INSTALAÇÃO', 'INSTALACIÓN'],
        'UNINSTALL': ['DESINSTALAÇÃO', 'DESINSTALACIÓN'],
        'UPDATE': ['ATUALIZAÇÃO', 'ACTUALIZACIÓN'],
        'DOWNGRADE': ['REVERSÃO DE VERSÃO', 'REVERTIR VERSIÓN'],
        'BATCH INSTALL': ['INSTALAÇÃO EM LOTE', 'INSTALACIÓN POR LOTES'],
        'BATCH UNINSTALL': ['DESINSTALAÇÃO EM LOTE', 'DESINSTALACIÓN POR LOTES'],
        'can': ['pode', 'puede'],
        'declares': ['declara', 'declara'],
        '— what it': ['— o que ele', '— lo que'],
        '. All AUR packages are community-maintained and are not officially verified by Arch Linux or the original developers.': [
            '. Todos os pacotes AUR são mantidos pela comunidade e não são verificados oficialmente pelo Arch Linux nem pelos desenvolvedores originais.',
            '. Todos los paquetes AUR los mantiene la comunidad y no están verificados oficialmente por Arch Linux ni por sus desarrolladores originales.'],
        'ownership of this app on Flathub': [
            'a propriedade deste aplicativo no Flathub', 'la titularidad de esta aplicación en Flathub'],
        ', so you\'re getting it from the official source.': [
            ', portanto você o obtém da fonte oficial.', ', por lo que la obtiene de la fuente oficial.'],
        'on Flathub. It may be community-maintained or a repackaging rather than published by the original developer — for example, many popular proprietary apps (Spotify, Discord, …) are packaged by volunteers, not the vendor.': [
            'no Flathub. Pode ser mantido pela comunidade, e não publicado pelo desenvolvedor original — por exemplo, aplicativos proprietários conhecidos são empacotados por voluntários.',
            'en Flathub. Puede que lo mantenga la comunidad en vez del desarrollador original — por ejemplo, aplicaciones privativas conocidas son empaquetadas por voluntarios.'],
        '. Its source code is publicly available, so it can be independently inspected and audited.': [
            '. Seu código-fonte é público e pode ser inspecionado e auditado independentemente.',
            '. Su código fuente es público y puede inspeccionarse y auditarse de forma independiente.'],
        '. Its source code is not public, so it cannot be independently audited — you\'re trusting the developer.': [
            '. Seu código-fonte não é público, portanto não pode ser auditado independentemente — você confia no desenvolvedor.',
            '. Su código fuente no es público, por lo que no se puede auditar de forma independiente — confía en el desarrollador.'],
        'Ctrl+K Command palette  •  / Search  •  Esc Clear/Close  •  Ctrl+H Home  •  Ctrl+I Installed  •  Ctrl+U Updates  •  Ctrl+A Activity  •  Ctrl+D Disk  •  Ctrl+Shift+U Update All  •  Ctrl+E Export': [
            'Ctrl+K Paleta de comandos  •  / Buscar  •  Esc Limpar/Fechar  •  Ctrl+H Início  •  Ctrl+I Instalados  •  Ctrl+U Atualizações  •  Ctrl+A Atividade  •  Ctrl+D Disco  •  Ctrl+Shift+U Atualizar tudo  •  Ctrl+E Exportar',
            'Ctrl+K Paleta de comandos  •  / Buscar  •  Esc Borrar/Cerrar  •  Ctrl+H Inicio  •  Ctrl+I Instalados  •  Ctrl+U Actualizaciones  •  Ctrl+A Actividad  •  Ctrl+D Disco  •  Ctrl+Shift+U Actualizar todo  •  Ctrl+E Exportar'],
        'Heuristic hints only — NOT a safety check. A clean result does not mean the package is safe; these patterns are easily evaded and can be false alarms. Read the PKGBUILD.': [
            'Apenas sugestões heurísticas — NÃO são uma verificação de segurança. Uma análise limpa não garante que o pacote seja seguro; esses padrões são fáceis de contornar e podem causar falsos alarmes. Leia o PKGBUILD.',
            'Solo indicios heurísticos — NO son una comprobación de seguridad. Un análisis limpio no garantiza que el paquete sea seguro; estos patrones son fáciles de evitar y pueden generar falsos positivos. Lea el PKGBUILD.'],
        'Pipes a download straight into a shell (runs remote code unconditionally).': [
            'Envia uma transferência diretamente para o shell (executa código remoto sem restrições).',
            'Envía una descarga directamente al shell (ejecuta código remoto sin restricciones).'],
        'base64 is rarely needed in a PKGBUILD — inspect what is being encoded/decoded.': [
            'base64 raramente é necessário em um PKGBUILD — examine o que é codificado ou decodificado.',
            'base64 rara vez es necesario en un PKGBUILD — examine lo que se codifica o decodifica.'],
        'Long base64-looking literal — could be an embedded payload.': [
            'Sequência longa semelhante a base64 — pode conter código embutido.',
            'Cadena larga similar a base64 — podría contener código incrustado.'],
        'eval runs a constructed string — inspect what it executes.': [
            'eval executa uma cadeia construída — examine o que ela executa.',
            'eval ejecuta una cadena construida — examine lo que ejecuta.'],
        'Long hex-escape run — possible obfuscated payload.': [
            'Sequência longa de escapes hexadecimais — possível código ofuscado.',
            'Secuencia larga de escapes hexadecimales — posible código ofuscado.'],
        'Network command in the build (sources should be declared in source=(), fetched by makepkg).': [
            'Comando de rede na compilação (as fontes devem constar em source=() e ser baixadas pelo makepkg).',
            'Comando de red durante la compilación (las fuentes deben figurar en source=() y descargarse con makepkg).'],
        'Touches sensitive user/system files (ssh, dotfiles, sudoers, crontab, autostart).': [
            'Acessa arquivos sensíveis do usuário ou sistema (ssh, configurações ocultas, sudoers, crontab, inicialização automática).',
            'Accede a archivos sensibles del usuario o sistema (ssh, configuraciones ocultas, sudoers, crontab, inicio automático).'],
        'Sets a setuid/setgid bit.': ['Define um bit setuid/setgid.', 'Establece un bit setuid/setgid.'],
        'sudo inside a PKGBUILD — makepkg handles privilege escalation itself.': [
            'sudo dentro de um PKGBUILD — o makepkg gerencia a elevação de privilégios.',
            'sudo dentro de un PKGBUILD — makepkg gestiona la elevación de privilegios.'],
        'Recursive delete targeting $HOME or an absolute system path (not the build dir).': [
            'Exclusão recursiva direcionada a $HOME ou a um caminho absoluto do sistema (não ao diretório de compilação).',
            'Eliminación recursiva dirigida a $HOME o a una ruta absoluta del sistema (no al directorio de compilación).'],
        'npm/bun/pnpm/yarn install in build or install hook — the Atomic Arch (June 2026) supply-chain attack vector. Legitimate in build() for Node.js projects; highly suspicious in .install hooks or when installing packages not declared as build dependencies.': [
            'npm/bun/pnpm/yarn install na compilação ou no gancho de instalação — vetor do ataque à cadeia de suprimentos Atomic Arch (junho de 2026). Legítimo em build() de projetos Node.js; suspeito em ganchos .install ou com pacotes não declarados como dependências de compilação.',
            'npm/bun/pnpm/yarn install en la compilación o en el gancho de instalación — vector del ataque a la cadena de suministro Atomic Arch (junio de 2026). Legítimo en build() de proyectos Node.js; sospechoso en ganchos .install o con paquetes no declarados como dependencias de compilación.'],
        'Checksum array contains SKIP — that source file is not cryptographically verified. Normal for VCS sources (git+, svn+, hg+); suspicious for binary or archive downloads.': [
            'A lista de somas de verificação contém SKIP — esse arquivo-fonte não é verificado criptograficamente. Normal para fontes VCS (git+, svn+, hg+); suspeito para binários ou arquivos compactados.',
            'La lista de sumas contiene SKIP — ese archivo fuente no se verifica criptográficamente. Es normal para fuentes VCS (git+, svn+, hg+); sospechoso para binarios o archivos comprimidos.'],
        'Reference to a temporary file-upload service — a known data-exfiltration channel (used by the Atomic Arch payload to send stolen credentials via temp.sh).': [
            'Referência a um serviço temporário de envio de arquivos — canal conhecido de vazamento de dados (usado pelo ataque Atomic Arch para enviar credenciais roubadas via temp.sh).',
            'Referencia a un servicio temporal de envío de archivos — canal conocido de filtración de datos (usado por el ataque Atomic Arch para enviar credenciales robadas mediante temp.sh).'],
        'Enables or starts a systemd service. Normal for packages that ship daemons; review the bundled unit file for unexpected network access or persistence.': [
            'Ativa ou inicia um serviço systemd. Normal para pacotes com daemons; revise a unidade para identificar acessos inesperados à rede ou persistência.',
            'Activa o inicia un servicio systemd. Normal para paquetes con servicios; revise la unidad para detectar accesos inesperados a la red o persistencia.'],
        'Bash-native reverse shell — a /dev/tcp (or /dev/udp) redirect, the classic "bash -i >& /dev/tcp/host/port" backdoor.': [
            'Shell reverso em Bash — redirecionamento para /dev/tcp (ou /dev/udp), a porta dos fundos clássica "bash -i >& /dev/tcp/host/port".',
            'Shell inversa de Bash — redirección a /dev/tcp (o /dev/udp), la puerta trasera clásica "bash -i >& /dev/tcp/host/port".'],
        'Language-level reverse-shell primitive (Python/Ruby/Perl/PHP socket call) — almost never belongs in a PKGBUILD.': [
            'Recurso de shell reverso em linguagem de programação (socket de Python/Ruby/Perl/PHP) — quase nunca é apropriado em um PKGBUILD.',
            'Función de shell inversa en un lenguaje de programación (socket de Python/Ruby/Perl/PHP) — casi nunca corresponde en un PKGBUILD.'],
        'Opens a listener (nc/ncat -l or socat LISTEN) — a bind shell / backdoor setup.': [
            'Abre uma porta de escuta (nc/ncat -l ou socat LISTEN) — possível shell remoto ou porta dos fundos.',
            'Abre un puerto de escucha (nc/ncat -l o socat LISTEN) — posible shell remota o puerta trasera.'],
        'Reads credential/keyring stores (shadow, GnuPG, keyring files, browser profiles, .netrc) — these have no business in a package build.': [
            'Lê armazenamentos de credenciais (shadow, GnuPG, chaveiros, perfis de navegadores, .netrc) — não deveriam ser acessados durante a compilação.',
            'Lee almacenes de credenciales (shadow, GnuPG, llaveros, perfiles de navegadores, .netrc) — no deberían accederse durante la compilación.'],
        'A private SSH key (id_rsa/id_ed25519/id_ecdsa) on a line with a network command, pipe or redirect — reading a key is one thing, sending it is exfiltration.': [
            'Chave SSH privada (id_rsa/id_ed25519/id_ecdsa) na mesma linha de um comando de rede ou redirecionamento — enviar a chave é vazamento de dados.',
            'Clave SSH privada (id_rsa/id_ed25519/id_ecdsa) en la misma línea que un comando de red o redirección — enviarla supone una filtración de datos.'],
        'Installs a systemd .timer unit — a more covert persistence vector than a plain service (a cron replacement that runs on a schedule).': [
            'Instala uma unidade .timer do systemd — mecanismo de persistência mais discreto do que um serviço comum (substitui o cron).',
            'Instala una unidad .timer de systemd — mecanismo de persistencia más discreto que un servicio normal (sustituye a cron).'],
        'Installs a cron job (crontab -, /etc/cron.d, /var/spool/cron) — a persistence mechanism.': [
            'Instala uma tarefa cron (crontab -, /etc/cron.d, /var/spool/cron) — mecanismo de persistência.',
            'Instala una tarea cron (crontab -, /etc/cron.d, /var/spool/cron) — mecanismo de persistencia.'],
        'Writes /etc/rc.local or references rc-local.service — boot-time persistence.': [
            'Escreve em /etc/rc.local ou referencia rc-local.service — persistência na inicialização.',
            'Escribe en /etc/rc.local o hace referencia a rc-local.service — persistencia al iniciar.'],
        'Appends to a user shell config (.bashrc/.zshrc/.profile) — injects code that runs on every shell start (distinct from merely reading these files).': [
            'Acrescenta conteúdo à configuração do shell (.bashrc/.zshrc/.profile) — injeta código executado sempre que o shell inicia (diferente de apenas ler esses arquivos).',
            'Añade contenido a la configuración del shell (.bashrc/.zshrc/.profile) — inyecta código que se ejecuta al iniciar el shell (distinto de solo leer estos archivos).'],
        'Builds a string from octal/hex escapes via printf — a common way to hide a command before eval/sh.': [
            'Constrói uma cadeia com escapes octais/hexadecimais via printf — método comum para ocultar um comando antes de eval/sh.',
            'Construye una cadena con escapes octales/hexadecimales mediante printf — método común para ocultar un comando antes de eval/sh.'],
        'Decompresses (gzip -d/gunzip/zcat) straight into a shell — compressed-payload execution.': [
            'Descompacta (gzip -d/gunzip/zcat) diretamente para o shell — executa código comprimido.',
            'Descomprime (gzip -d/gunzip/zcat) directamente en el shell — ejecuta código comprimido.'],
        'xxd -r reverses a hex dump — another decode-then-run obfuscation vector.': [
            'xxd -r reverte uma representação hexadecimal — outro método de ofuscação antes da execução.',
            'xxd -r revierte un volcado hexadecimal — otro método de ofuscación antes de la ejecución.'],
        'provides=/conflicts= lists a core system package — a takeover vector that can hijack or block an essential package.': [
            'provides=/conflicts= inclui um pacote essencial do sistema — possível tomada de controle ou bloqueio de um pacote essencial.',
            'provides=/conflicts= incluye un paquete esencial del sistema — posible suplantación o bloqueo de un paquete esencial.'],
        'Uses md5sums/sha1sums — MD5 and SHA1 are cryptographically broken; prefer sha256/sha512/b2.': [
            'Usa md5sums/sha1sums — MD5 e SHA1 são criptograficamente inseguros; prefira sha256/sha512/b2.',
            'Usa md5sums/sha1sums — MD5 y SHA1 ya no son seguros; prefiera sha256/sha512/b2.'],
        'A plain-http:// source download — vulnerable to MITM tampering; prefer https.': [
            'Transferência de fonte via http:// — vulnerável a alterações durante o transporte; prefira https.',
            'Descarga de fuente mediante http:// — vulnerable a alteraciones en tránsito; prefiera https.'],
        'setcap grants a dangerous file capability (cap_setuid, cap_sys_admin, cap_dac_override, …) — capability-based privilege escalation, subtler than chmod +s.': [
            'setcap concede capacidades perigosas (cap_setuid, cap_sys_admin, cap_dac_override, …) — elevação de privilégios mais discreta do que chmod +s.',
            'setcap concede capacidades peligrosas (cap_setuid, cap_sys_admin, cap_dac_override, …) — elevación de privilegios más discreta que chmod +s.'],
        'LD_PRELOAD / /etc/ld.so.preload — library injection used by rootkits and keyloggers.': [
            'LD_PRELOAD / /etc/ld.so.preload — injeção de bibliotecas usada por rootkits e programas de captura de teclas.',
            'LD_PRELOAD / /etc/ld.so.preload — inyección de bibliotecas usada por rootkits y registradores de teclas.'],
        'Pipes a remote URL into a shell via process substitution — runs remote code unconditionally (the Atomic Arch delivery mechanism).': [
            'Envia uma URL remota para o shell por substituição de processo — executa código remoto sem restrições (mecanismo do ataque Atomic Arch).',
            'Envía una URL remota al shell mediante sustitución de procesos — ejecuta código remoto sin restricciones (mecanismo del ataque Atomic Arch).'],
        'Writes a systemd .service or .timer unit file to an absolute system path — install hooks with root privileges can create persistent services.': [
            'Escreve uma unidade .service ou .timer do systemd em um caminho absoluto — ganchos de instalação privilegiados podem criar serviços persistentes.',
            'Escribe una unidad .service o .timer de systemd en una ruta absoluta — los ganchos privilegiados pueden crear servicios persistentes.'],
        'Writes to a shell init file (.bashrc, .zshrc, .profile, bash_profile) via > or tee -a — injects code that runs on every shell start (extends shell_function_inject which catches >> appends).': [
            'Escreve em um arquivo de inicialização do shell (.bashrc, .zshrc, .profile, bash_profile) via > ou tee -a — injeta código executado a cada início do shell.',
            'Escribe en un archivo de inicio del shell (.bashrc, .zshrc, .profile, bash_profile) mediante > o tee -a — inyecta código que se ejecuta al iniciar el shell.'],
        'Writes to an absolute system path outside build/install directories — package installs should confine writes to $pkgdir.': [
            'Escreve em um caminho absoluto fora dos diretórios de compilação/instalação — o pacote deve limitar as gravações a $pkgdir.',
            'Escribe en una ruta absoluta fuera de los directorios de compilación/instalación — el paquete debe limitar las escrituras a $pkgdir.'],
        'Network fetch or pipe-to-shell inside package() — package() should only install already-built files; fetching and running code here is a classic install-time backdoor.': [
            'Transferência de rede ou execução direta no shell dentro de package() — essa função só deve instalar arquivos já compilados; baixar e executar código aqui pode criar uma porta dos fundos.',
            'Descarga de red o ejecución directa en el shell dentro de package() — esa función solo debe instalar archivos ya compilados; descargar y ejecutar código aquí puede crear una puerta trasera.'],
        'A remote http(s) source is not checksum-verified (SKIP/absent) — unlike a VCS source (pinned by commit) this tarball can be swapped at the host with no integrity check.': [
            'Uma fonte remota http(s) não tem soma de verificação (SKIP/ausente) — ao contrário de uma fonte VCS fixada por commit, esse arquivo pode ser trocado no servidor sem verificação.',
            'Una fuente remota http(s) no tiene suma de verificación (SKIP/ausente) — a diferencia de una fuente VCS fijada por revisión, ese archivo puede sustituirse en el servidor sin verificación.'],
        'A source host in the PKGBUILD is not declared in .SRCINFO — .SRCINFO (what the AUR page and reviewers read) hides where this build actually downloads from. makepkg uses the PKGBUILD.': [
            'Um servidor de origem do PKGBUILD não consta em .SRCINFO — os dados exibidos no AUR ocultam de onde a compilação baixa arquivos. O makepkg usa o PKGBUILD.',
            'Un servidor de origen del PKGBUILD no figura en .SRCINFO — los datos mostrados en AUR ocultan de dónde descarga archivos la compilación. makepkg usa el PKGBUILD.'],
    };
    for (const [source, translations] of Object.entries(extraLabels)) {
        if (!(source in ptBR)) ptBR[source] = translations[0];
        if (!(source in ptPT)) ptPT[source] = translations[0];
        if (!(source in es)) es[source] = translations[1];
    }
    Object.assign(ptPT, {
        'Password': 'Palavra-passe',
        'Enter your password:': 'Introduza a sua palavra-passe:',
        'Install queue': 'Fila de instalação',
        'No description available': 'Nenhuma descrição disponível',
        'Your system name': 'O seu nome no sistema',
        'Search packages…': 'Pesquisar pacotes…',
        'Filter by name…': 'Filtrar por nome…',
        'Filter activity by package name': 'Filtrar atividade pelo nome do pacote',
        'User': 'Utilizador',
        'Unknown Developer': 'Programador desconhecido',
        'No files match the filter.': 'Nenhum ficheiro corresponde ao filtro.',
        'Filter installed files': 'Filtrar ficheiros instalados',
        '🔍 Filter files…': '🔍 Filtrar ficheiros…',
        'Installed files': 'Ficheiros instalados',
        'System tray': 'Área de notificação',
        'Show app suggestions': 'Mostrar sugestões de aplicações',
        'Browse apps': 'Explorar aplicações',
        'Packages you’ve collected to install together. They install in one batch through the normal confirmation flow.':
            'Pacotes reunidos para instalação conjunta. Serão instalados em lote após a confirmação.',
    });

    function translate(original, dictionary) {
        if (Object.prototype.hasOwnProperty.call(dictionary, original)) return dictionary[original];
        for (const suffix of [' Open-source license.', ' Proprietary license.']) {
            if (original.endsWith(suffix)) {
                const head = original.slice(0, -suffix.length);
                const translated = translate(head, dictionary);
                if (translated !== head)
                    return translated + ' ' + translate(suffix.trim(), dictionary);
            }
        }
        const pt = dictionary !== es;
        const phrase = (portuguese, spanish) => pt ? portuguese : spanish;
        let match;
        if ((match = /^(\d+) things need your attention\.$/.exec(original)))
            return phrase(`${match[1]} itens precisam de sua atenção.`, `${match[1]} elementos requieren su atención.`);
        if (/^update available$/.test(original))
            return phrase('atualização disponível', 'actualización disponible');
        if (/^updates available$/.test(original))
            return phrase('atualizações disponíveis', 'actualizaciones disponibles');
        if (/^item to review$/.test(original))
            return phrase('item para revisar', 'elemento que revisar');
        if (/^items to review$/.test(original))
            return phrase('itens para revisar', 'elementos que revisar');
        if ((match = /^(\d+) orphan packages?$/.exec(original)))
            return phrase(`${match[1]} pacotes órfãos`, `${match[1]} paquetes huérfanos`);
        if ((match = /^(\d+) unread news since last sync$/.exec(original)))
            return phrase(`${match[1]} notícias não lidas desde a última sincronização`, `${match[1]} noticias sin leer desde la última sincronización`);
        if ((match = /^(\d+) \.pacnew files? to review$/.exec(original)))
            return phrase(`${match[1]} arquivos .pacnew para revisar`, `${match[1]} archivos .pacnew que revisar`);
        if ((match = /^Databases synced (.+) ago$/.exec(original)))
            return phrase(`Bases de dados sincronizadas há ${match[1]}`, `Bases de datos sincronizadas hace ${match[1]}`);
        if ((match = /^([0-9]+) config files? to review$/.exec(original)))
            return phrase(`${match[1]} arquivos de configuração para revisar`, `${match[1]} archivos de configuración que revisar`);
        if ((match = /^([0-9]+) unread Arch news items?$/.exec(original)))
            return phrase(`${match[1]} notícias do Arch não lidas`, `${match[1]} noticias de Arch sin leer`);
        if ((match = /^([0-9]+) packages? with a low reputation score$/.exec(original)))
            return phrase(`${match[1]} pacotes com baixa reputação`, `${match[1]} paquetes con baja reputación`);
        if ((match = /^(Install|Uninstall) Selected \((\d+)\)$/.exec(original)))
            return phrase(`${match[1] === 'Install' ? 'Instalar' : 'Desinstalar'} selecionados (${match[2]})`,
                `${match[1] === 'Install' ? 'Instalar' : 'Desinstalar'} seleccionados (${match[2]})`);
        if ((match = /^Updated · (.+)$/.exec(original)))
            return phrase(`Atualizado · ${match[1]}`, `Actualizado · ${match[1]}`);
        if ((match = /^Community-maintained · builds latest (.+) \(may be unstable\)$/.exec(original)))
            return phrase(`Mantido pela comunidade · compila a revisão ${match[1]} mais recente (pode ser instável)`,
                `Mantenido por la comunidad · compila la revisión ${match[1]} más reciente (puede ser inestable)`);
        if ((match = /^(.+) icon$/.exec(original)))
            return phrase(`Ícone de ${match[1]}`, `Icono de ${match[1]}`);
        if ((match = /^\+(\d+) more$/.exec(original)))
            return phrase(`+${match[1]} outros`, `+${match[1]} más`);
        if ((match = /^(\d+) packages? installed as dependencies, no longer required$/.exec(original)))
            return phrase(`${match[1]} pacotes instalados como dependências não são mais necessários`,
                `${match[1]} paquetes instalados como dependencias ya no son necesarios`);
        if ((match = /^(.+) cached · clear tarballs for packages no longer installed$/.exec(original)))
            return phrase(`${match[1]} em cache · limpar arquivos de pacotes não instalados`,
                `${match[1]} en caché · borrar archivos de paquetes ya desinstalados`);
        if ((match = /^Showing the first (.+) of (.+) files — use the filter to narrow down\.$/.exec(original)))
            return phrase(`Mostrando os primeiros ${match[1]} de ${match[2]} arquivos — use o filtro para restringir a lista.`,
                `Mostrando los primeros ${match[1]} de ${match[2]} archivos — utilice el filtro para reducir la lista.`);
        if ((match = /^(.+) folder$/.exec(original)))
            return phrase(`Pasta ${match[1]}`, `Carpeta ${match[1]}`);
        if ((match = /^Filesystem path (.+)$/.exec(original)))
            return phrase(`Caminho no sistema de arquivos: ${match[1]}`,
                `Ruta del sistema de archivos: ${match[1]}`);
        if ((match = /^Filesystem: (.+)$/.exec(original)))
            return phrase(`Sistema de arquivos: ${match[1]}`, `Sistema de archivos: ${match[1]}`);
        if ((match = /^Socket: (.+)$/.exec(original)))
            return phrase(`Socket: ${match[1]}`, `Socket: ${match[1]}`);
        if ((match = /^Device: (.+)$/.exec(original)))
            return phrase(`Dispositivo: ${match[1]}`, `Dispositivo: ${match[1]}`);
        if ((match = /^(\d+(?:\.\d+)?) yr$/.exec(original)))
            return phrase(`${match[1]} anos`, `${match[1]} años`);
        if ((match = /^Unknown package id: (.+)$/.exec(original)))
            return phrase(`Identificador de pacote desconhecido: ${match[1]}`,
                `Identificador de paquete desconocido: ${match[1]}`);
        if ((match = /^Known-malicious indicator from the June 2026 Atomic Arch campaign: (.+) matches "(.+)"$/.exec(original)))
            return phrase(`Indicador malicioso conhecido do ataque Atomic Arch de junho de 2026: ${match[1]} corresponde a "${match[2]}"`,
                `Indicador malicioso conocido del ataque Atomic Arch de junio de 2026: ${match[1]} coincide con "${match[2]}"`);
        if ((match = /^Unknown category: (.+)$/.exec(original)))
            return phrase(`Categoria desconhecida: ${match[1]}`, `Categoría desconocida: ${match[1]}`);
        if ((match = /^Failed to communicate with backend: (.+)$/.exec(original)))
            return phrase(`Falha na comunicação com o serviço: ${match[1]}`,
                `Falló la comunicación con el servicio: ${match[1]}`);
        if ((match = /^Build-time dependencies: (.+)\.$/.exec(original)))
            return phrase(`Dependências de compilação: ${match[1]}.`,
                `Dependencias de compilación: ${match[1]}.`);
        if ((match = /^Overwrite (.+) with the new default and delete the \.pacnew\? Any changes you made to this file will be lost\.$/.exec(original)))
            return phrase(`Substituir ${match[1]} pela nova versão padrão e excluir o .pacnew? Suas alterações neste arquivo serão perdidas.`,
                `¿Sobrescribir ${match[1]} con la nueva versión predeterminada y eliminar el .pacnew? Se perderán sus cambios en este archivo.`);
        if ((match = /^Delete (.+) and keep your current config unchanged\?$/.exec(original)))
            return phrase(`Excluir ${match[1]} e manter a configuração atual?`,
                `¿Eliminar ${match[1]} y conservar la configuración actual?`);
        if ((match = /^active mirrors?(?: · updated (.+))?$/.exec(original)))
            return phrase(`espelhos ativos${match[1] ? ` · atualizados em ${match[1]}` : ''}`,
                `réplicas activas${match[1] ? ` · actualizadas el ${match[1]}` : ''}`);
        if ((match = /^📦 A pre-regeneration backup is available \(taken (.+) min ago\)\.$/.exec(original)))
            return phrase(`📦 Há uma cópia de segurança anterior (feita há ${match[1]} min).`,
                `📦 Hay una copia de seguridad anterior (realizada hace ${match[1]} min).`);
        if ((match = /^No results for “(.+)”$/.exec(original)))
            return phrase(`Nenhum resultado para “${match[1]}”`, `Ningún resultado para «${match[1]}»`);
        if ((match = /^(\d+) packages?$/.exec(original)))
            return phrase(`${match[1]} pacote${match[1] === '1' ? '' : 's'}`,
                `${match[1]} paquete${match[1] === '1' ? '' : 's'}`);
        if ((match = /^Sources \((\d+)\)$/.exec(original)))
            return phrase(`Fontes (${match[1]})`, `Orígenes (${match[1]})`);
        if ((match = /^([0-9]+) installed packages? depend on this$/.exec(original)))
            return phrase(`${match[1]} pacotes instalados dependem deste`, `${match[1]} paquetes instalados dependen de este`);
        if ((match = /^Removing it may also remove or break: (.+)\.$/.exec(original)))
            return phrase(`Removê-lo também pode remover ou danificar: ${match[1]}.`,
                `Eliminarlo también puede quitar o dañar: ${match[1]}.`);
        if ((match = /^Maintainer changed since you installed: (.+) → (.+)\.$/.exec(original)))
            return phrase(`O mantenedor mudou desde a instalação: ${match[1]} → ${match[2]}.`,
                `Cambió el responsable desde la instalación: ${match[1]} → ${match[2]}.`);
        if ((match = /^Package databases last synced (.+) ago\. Update from the Updates page \(a full upgrade — never a bare sync\)\.$/.exec(original)))
            return phrase(`Bases de dados sincronizadas há ${match[1]}. Atualize na página Atualizações (atualização completa, nunca apenas sincronização).`,
                `Bases de datos sincronizadas hace ${match[1]}. Actualice desde Actualizaciones (actualización completa, nunca solo sincronización).`);
        if ((match = /^Can be refreshed with (.+) to use the fastest mirrors\.$/.exec(original)))
            return phrase(`Pode ser atualizada com ${match[1]} para usar os espelhos mais rápidos.`,
                `Se puede actualizar con ${match[1]} para usar las réplicas más rápidas.`);
        if ((match = /^archlinux-keyring updated (\d+) days ago\.$/.exec(original)))
            return phrase(`archlinux-keyring atualizado há ${match[1]} dias.`,
                `archlinux-keyring se actualizó hace ${match[1]} días.`);
        if ((match = /^archlinux-keyring was last updated (\d+) days ago\. A stale keyring causes “invalid or corrupted package \(PGP signature\)” errors — refresh it before a big upgrade\.$/.exec(original)))
            return phrase(`archlinux-keyring foi atualizado há ${match[1]} dias. Um chaveiro antigo causa erros de assinatura PGP — atualize-o antes de uma atualização grande.`,
                `archlinux-keyring se actualizó hace ${match[1]} días. Un llavero antiguo causa errores de firma PGP — actualícelo antes de una actualización importante.`);
        if ((match = /^The AUR package index is (\d+) days old\. Refresh it so dependency resolution sees recently-added packages\.$/.exec(original)))
            return phrase(`O índice AUR tem ${match[1]} dias. Atualize-o para localizar dependências adicionadas recentemente.`,
                `El índice de AUR tiene ${match[1]} días. Actualícelo para localizar dependencias añadidas recientemente.`);
        if ((match = /^AUR package index refreshed (\d+) days ago\.$/.exec(original)))
            return phrase(`Índice de pacotes AUR atualizado há ${match[1]} dias.`,
                `Índice de paquetes AUR actualizado hace ${match[1]} días.`);
        if ((match = /^(\d+) config files? left by updates need review and merging\.$/.exec(original)))
            return phrase(`${match[1]} arquivos de configuração deixados por atualizações precisam ser revisados e mesclados.`,
                `${match[1]} archivos de configuración de actualizaciones deben revisarse y combinarse.`);
        if ((match = /^(\d+) packages? installed as dependencies but no longer required by anything\.$/.exec(original)))
            return phrase(`${match[1]} pacotes instalados como dependências não são mais necessários.`,
                `${match[1]} paquetes instalados como dependencias ya no son necesarios.`);
        if ((match = /^(.+) in the pacman cache\. Cleaning keeps the cache for installed packages, so downgrades still work\.$/.exec(original)))
            return phrase(`${match[1]} no cache do pacman. A limpeza preserva o cache dos pacotes instalados para permitir reverter versões.`,
                `${match[1]} en la caché de pacman. La limpieza conserva los paquetes instalados para poder volver a versiones anteriores.`);
        if ((match = /^([0-9]+) warnings?$/.exec(original)))
            return phrase(`${match[1]} avisos`, `${match[1]} advertencias`);
        if ((match = /^([0-9]+) notes?$/.exec(original)))
            return phrase(`${match[1]} observações`, `${match[1]} observaciones`);
        if ((match = /^Checking (\d+) packages?…$/.exec(original)))
            return phrase(`Verificando ${match[1]} pacotes…`, `Comprobando ${match[1]} paquetes…`);
        if ((match = /^Queue \((\d+)\)$/.exec(original)))
            return phrase(`Fila (${match[1]})`, `Cola (${match[1]})`);
        if ((match = /^(\d+) selected$/.exec(original)))
            return phrase(`${match[1]} selecionados`, `${match[1]} seleccionados`);
        if ((match = /^Update (\d+)$/.exec(original)))
            return phrase(`Atualizar ${match[1]}`, `Actualizar ${match[1]}`);
        if ((match = /^Install (.+)\?$/.exec(original)))
            return phrase(`Instalar ${match[1]}?`, `¿Instalar ${match[1]}?`);
        if ((match = /^Remove (.+)\?$/.exec(original)))
            return phrase(`Remover ${match[1]}?`, `¿Quitar ${match[1]}?`);
        if ((match = /^Update (.+)\?$/.exec(original)))
            return phrase(`Atualizar ${match[1]}?`, `¿Actualizar ${match[1]}?`);
        if ((match = /^Downgrade (.+)\?$/.exec(original)))
            return phrase(`Reverter a versão de ${match[1]}?`, `¿Revertir la versión de ${match[1]}?`);
        if ((match = /^Permissions \((\d+)\)$/.exec(original)))
            return phrase(`Permissões (${match[1]})`, `Permisos (${match[1]})`);
        if ((match = /^Dependency tree \((\d+) direct\)$/.exec(original)))
            return phrase(`Árvore de dependências (${match[1]} diretas)`, `Árbol de dependencias (${match[1]} directas)`);
        if ((match = /^Dependencies \((\d+) required(?:, (\d+) optional)?\)$/.exec(original)))
            return phrase(`Dependências (${match[1]} obrigatórias${match[2] ? `, ${match[2]} opcionais` : ''})`,
                `Dependencias (${match[1]} obligatorias${match[2] ? `, ${match[2]} opcionales` : ''})`);
        if ((match = /^Available from (\d+) sources$/.exec(original)))
            return phrase(`Disponível em ${match[1]} fontes`, `Disponible en ${match[1]} orígenes`);
        if ((match = /^(\d+) files?$/.exec(original)))
            return phrase(`${match[1]} arquivo${match[1] === '1' ? '' : 's'}`,
                `${match[1]} archivo${match[1] === '1' ? '' : 's'}`);
        if ((match = /^(Installing|Uninstalling|Removing) (\d+) package\(s\)(\.\.\.|…)$/.exec(original))) {
            const verb = {Installing: ['Instalando', 'Instalando'], Uninstalling: ['Desinstalando', 'Desinstalando'],
                Removing: ['Removendo', 'Eliminando']}[match[1]];
            return phrase(`${verb[0]} ${match[2]} pacote(s)${match[3]}`,
                `${verb[1]} ${match[2]} paquete(s)${match[3]}`);
        }
        return original;
    }

    // Keep the English source for nodes we changed so switching locale restores it,
    // while fresh text written by Atlas (or a provider) is translated from that text.
    const originals = new WeakMap();
    let dictionary = null;
    let observer;
    let localeRequest = 0;
    const englishTitle = document.title;

    function localizedValue(node, key, value) {
        const previous = originals.get(node)?.get(key);
        const source = previous && value === previous.localized ? previous.source : value;
        const localized = dictionary ? translate(source, dictionary) : source;
        if (localized !== value) {
            let entries = originals.get(node);
            if (!entries) {
                entries = new Map();
                originals.set(node, entries);
            }
            entries.set(key, {source, localized});
        }
        return localized;
    }

    function localize(root) {
        if (root.nodeType === Node.TEXT_NODE) {
            const text = root.nodeValue;
            const original = text.trim();
            const localized = localizedValue(root, 'text', original);
            if (localized !== original) root.nodeValue = text.replace(original, localized);
            return;
        }
        if (root.nodeType !== Node.ELEMENT_NODE || root.matches('script, style')) return;
        for (const attr of ['title', 'placeholder', 'aria-label', 'alt']) {
            const value = root.getAttribute(attr);
            if (value) {
                const localized = localizedValue(root, attr, value);
                if (localized !== value) root.setAttribute(attr, localized);
            }
        }
        for (const child of root.childNodes) localize(child);
    }

    // main.js waits for this before hiding the splash and rendering the dashboard.
    window.dinxLocaleReady = new Promise(resolve => {
        window.addEventListener('pywebviewready', async () => {
            const request = ++localeRequest;
            let selected;
            try {
                selected = (await window.pywebview.api.get_ui_locale()).replace('-', '_').toLowerCase();
            } catch (error) {
                console.warn('Atlas locale unavailable; using English', error);
                selected = 'en';
            }
            if (request !== localeRequest) return;
            dictionary = selected === 'pt_br' ? ptBR : selected === 'pt_pt' ? ptPT : selected === 'es' ? es : null;
            document.documentElement.lang = dictionary ? selected.replace('_', '-') : 'en';
            document.title = dictionary ? dictionary[englishTitle] || englishTitle : englishTitle;
            localize(document.body);
            if (!observer) {
                observer = new MutationObserver(records => {
                    for (const record of records) {
                        if (record.type === 'characterData' || record.type === 'attributes')
                            localize(record.target);
                        else for (const node of record.addedNodes) localize(node);
                    }
                });
                observer.observe(document.body, {
                    subtree: true, childList: true, characterData: true,
                    attributes: true, attributeFilter: ['title', 'placeholder', 'aria-label', 'alt']
                });
            }
            resolve();
        });
    });
})();
