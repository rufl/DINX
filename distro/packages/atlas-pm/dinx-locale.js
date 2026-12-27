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

    function localize(root, dictionary) {
        if (root.nodeType === Node.TEXT_NODE) {
            const text = root.nodeValue;
            const original = text.trim();
            if (Object.prototype.hasOwnProperty.call(dictionary, original))
                root.nodeValue = text.replace(original, dictionary[original]);
            return;
        }
        if (root.nodeType !== Node.ELEMENT_NODE || root.matches('script, style')) return;
        for (const attr of ['title', 'placeholder', 'aria-label']) {
            const original = root.getAttribute(attr);
            if (original && Object.prototype.hasOwnProperty.call(dictionary, original))
                root.setAttribute(attr, dictionary[original]);
        }
        for (const child of root.childNodes) localize(child, dictionary);
    }

    window.addEventListener('pywebviewready', async () => {
        const selected = (await window.pywebview.api.get_ui_locale()).replace('-', '_').toLowerCase();
        const dictionary = selected === 'pt_br' ? ptBR : selected === 'pt_pt' ? ptPT : selected === 'es' ? es : null;
        if (!dictionary) return;
        document.documentElement.lang = selected.replace('_', '-');
        document.title = dictionary[document.title] || document.title;
        localize(document.body, dictionary);
        new MutationObserver(records => {
            for (const record of records) {
                if (record.type === 'characterData') localize(record.target, dictionary);
                else for (const node of record.addedNodes) localize(node, dictionary);
            }
        }).observe(document.body, {subtree: true, childList: true, characterData: true});
    });
})();
