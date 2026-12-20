export const locales = ['pt-PT', 'es', 'en'] as const;

export const languages = [
  { code: 'pt-BR', label: 'PT-BR', href: '/' },
  { code: 'pt-PT', label: 'PT-PT', href: '/pt-pt/' },
  { code: 'es', label: 'ES', href: '/es/' },
  { code: 'en', label: 'EN', href: '/en/' }
];

export const tools = [
  {
    name: 'RediWM',
    category: 'Desktop',
    tag: 'shell',
    description: {
      'pt-BR': 'Wayland, janelas, arquivos e configurações em um único fluxo.',
      'pt-PT': 'Wayland, janelas, ficheiros e definições num único fluxo.',
      es: 'Wayland, ventanas, archivos y ajustes en un solo flujo.',
      en: 'Wayland, windows, files and settings in one focused flow.'
    },
    mark: 'R'
  },
  {
    name: 'Godot',
    category: 'Criação',
    tag: 'create',
    description: {
      'pt-BR': 'Crie jogos 2D e 3D sem carregar uma pilha inteira de software.',
      'pt-PT': 'Crie jogos 2D e 3D sem carregar uma pilha inteira de software.',
      es: 'Crea juegos 2D y 3D sin cargar una pila entera de software.',
      en: 'Build 2D and 3D games without carrying an entire software stack.'
    },
    mark: 'G'
  },
  {
    name: 'Pixelorama',
    category: 'Arte',
    tag: 'create',
    description: {
      'pt-BR': 'Pixel art direto ao ponto, com uma interface que não atrapalha.',
      'pt-PT': 'Pixel art directo ao ponto, com uma interface que não atrapalha.',
      es: 'Pixel art directo al grano, con una interfaz que no estorba.',
      en: 'Pixel art without detours, with an interface that stays out of the way.'
    },
    mark: 'P'
  },
  {
    name: 'Qtractor',
    category: 'Áudio',
    tag: 'sound',
    description: {
      'pt-BR': 'Grave, edite e arranje áudio com ferramentas que respeitam seu ritmo.',
      'pt-PT': 'Grave, edite e organize áudio com ferramentas que respeitam o seu ritmo.',
      es: 'Graba, edita y arregla audio con herramientas que respetan tu ritmo.',
      en: 'Record, edit and arrange audio with tools that respect your rhythm.'
    },
    mark: 'Q'
  },
  {
    name: 'Vengi VoxEdit',
    category: '3D & Voxel',
    tag: 'create',
    description: {
      'pt-BR': 'Modele mundos voxel com controle, velocidade e pouco ruído visual.',
      'pt-PT': 'Modele mundos voxel com controlo, velocidade e pouco ruído visual.',
      es: 'Modela mundos voxel con control, velocidad y poco ruido visual.',
      en: 'Shape voxel worlds with control, speed and very little visual noise.'
    },
    mark: 'V'
  },
  {
    name: 'Firefox',
    category: 'Web',
    tag: 'everyday',
    description: {
      'pt-BR': 'A web que você já conhece, pronta para continuar seu trabalho.',
      'pt-PT': 'A web que já conhece, pronta para continuar o seu trabalho.',
      es: 'La web que ya conoces, lista para continuar tu trabajo.',
      en: 'The web you already know, ready to keep your work moving.'
    },
    mark: 'F'
  }
];

export const copy = {
  'pt-BR': {
    lang: 'pt-BR',
    title: 'DINX Linux — uma distro pequena para ideias grandes',
    description: 'DINX é um Linux enxuto para criar, jogar e dar uma segunda vida a computadores que ainda têm muito para oferecer.',
    nav: { tools: 'Ferramentas', screenshots: 'Por dentro', about: 'Por que DINX', download: 'Baixar DINX' },
    eyebrow: 'Linux para quem faz',
    heroTitle: 'Menos sistema.\nMais espaço para criar.',
    heroText: 'DINX é uma distro pequena, rápida e cuidadosamente montada para criativos e jogadores. Sem tralha, sem menus infinitos, sem transformar seu computador em depósito.',
    primaryCta: 'Baixar a ISO',
    secondaryCta: 'Conhecer as ferramentas',
    releaseLabel: 'Alpha mais recente',
    releaseVersion: '0.1.0-alpha.17',
    releaseDate: '19 dez 2026',
    releaseSize: '1,4 GB · x86_64',
    releaseNote: 'RediWM como desktop padrão · dinit · Wayland',
    releaseCta: 'Download direto',
    trust: ['Código aberto', 'Sem systemd', 'Feita para durar'],
    statement: 'Um computador antigo não é lixo eletrônico. É matéria-prima.',
    statementText: 'DINX nasceu para provar que hardware esquecido ainda pode abrir espaço para uma vida criativa — com uma experiência simples para quem vem do macOS ou do Windows.',
    metrics: [
      { value: '01', label: 'desktop coeso, sem camadas sobrando' },
      { value: 'dinit', label: 'init simples e controlável' },
      { value: '∞', label: 'segunda vida para o seu hardware' }
    ],
    toolsEyebrow: 'A caixa de ferramentas',
    toolsTitle: 'Tudo que você precisa.\nNada que só ocupa espaço.',
    toolsText: 'Cada app entra porque resolve um problema de verdade. Interfaces simples, pacotes bem escolhidos e um desktop que não pede que você reaprenda a usar um computador.',
    toolsCta: 'Ver todas as ferramentas',
    galleryEyebrow: 'Por dentro da DINX',
    galleryTitle: 'Uma área de trabalho que deixa você trabalhar.',
    galleryText: 'RediWM reúne compositor, shell e ferramentas essenciais num fluxo só. Menos alternância, menos ruído, mais atenção no que você está fazendo.',
    galleryLabels: ['Desktop', 'Arquivos', 'Terminal', 'Configurações'],
    originEyebrow: 'A ideia por trás',
    originTitle: 'Antibloat não é uma estética.\nÉ respeito.',
    originText: 'Respeito pelo tempo de quem usa. Pela memória de máquinas modestas. Pelos arquivos que ficam no seu computador. Pela curiosidade de quem quer abrir uma ferramenta e entender o que ela faz.',
    originList: ['Base Artix + dinit', 'Wayland direto ao ponto', 'Ferramentas para arte, áudio e jogos', 'Experiência traduzida para PT-BR, PT-PT e ES'],
    finalEyebrow: 'Pronto para testar?',
    finalTitle: 'Dê uma segunda vida\nao seu computador.',
    finalText: 'Baixe a ISO, grave em um pendrive e experimente a DINX em modo live antes de instalar.',
    finalCta: 'Baixar DINX Alpha',
    finalLink: 'Ler o guia de instalação',
    footerNote: 'Software alpha público. Faça backup antes de testar.',
    footerLinks: ['GitHub', 'Releases', 'Documentação']
  },
  'pt-PT': {
    lang: 'pt-PT', title: 'DINX Linux — uma distro pequena para ideias grandes', description: 'DINX é um Linux enxuto para criar, jogar e dar uma segunda vida a computadores que ainda têm muito para oferecer.',
    nav: { tools: 'Ferramentas', screenshots: 'Por dentro', about: 'Porquê DINX', download: 'Descarregar DINX' }, eyebrow: 'Linux para quem cria', heroTitle: 'Menos sistema.\nMais espaço para criar.', heroText: 'DINX é uma distro pequena, rápida e cuidadosamente montada para criativos e jogadores. Sem tralha, sem menus infinitos, sem transformar o computador num depósito.', primaryCta: 'Descarregar a ISO', secondaryCta: 'Conhecer as ferramentas', releaseLabel: 'Alpha mais recente', releaseVersion: '0.1.0-alpha.17', releaseDate: '19 dez 2026', releaseSize: '1,4 GB · x86_64', releaseNote: 'RediWM como desktop padrão · dinit · Wayland', releaseCta: 'Download direto', trust: ['Código aberto', 'Sem systemd', 'Feita para durar'], statement: 'Um computador antigo não é lixo electrónico. É matéria-prima.', statementText: 'DINX nasceu para provar que hardware esquecido ainda pode abrir espaço para uma vida criativa — com uma experiência simples para quem vem do macOS ou do Windows.', metrics: [{ value: '01', label: 'desktop coeso, sem camadas sobrando' }, { value: 'dinit', label: 'init simples e controlável' }, { value: '∞', label: 'segunda vida para o seu hardware' }], toolsEyebrow: 'A caixa de ferramentas', toolsTitle: 'Tudo o que precisa.\nNada que só ocupa espaço.', toolsText: 'Cada app entra porque resolve um problema real. Interfaces simples, pacotes bem escolhidos e um desktop que não pede que reaprenda a usar um computador.', toolsCta: 'Ver todas as ferramentas', galleryEyebrow: 'Por dentro da DINX', galleryTitle: 'Uma área de trabalho que deixa trabalhar.', galleryText: 'RediWM reúne compositor, shell e ferramentas essenciais num só fluxo. Menos alternância, menos ruído, mais atenção no que está a fazer.', galleryLabels: ['Desktop', 'Ficheiros', 'Terminal', 'Definições'], originEyebrow: 'A ideia por trás', originTitle: 'Antibloat não é uma estética.\nÉ respeito.', originText: 'Respeito pelo tempo de quem usa. Pela memória de máquinas modestas. Pelos ficheiros que ficam no seu computador. Pela curiosidade de quem quer abrir uma ferramenta e perceber o que ela faz.', originList: ['Base Artix + dinit', 'Wayland direto ao ponto', 'Ferramentas para arte, áudio e jogos', 'Experiência traduzida para PT-BR, PT-PT e ES'], finalEyebrow: 'Pronto para testar?', finalTitle: 'Dê uma segunda vida\nao seu computador.', finalText: 'Descarregue a ISO, grave-a num pendrive e experimente a DINX em modo live antes de instalar.', finalCta: 'Descarregar DINX Alpha', finalLink: 'Ler o guia de instalação', footerNote: 'Software alpha público. Faça uma cópia de segurança antes de testar.', footerLinks: ['GitHub', 'Releases', 'Documentação']
  },
  es: {
    lang: 'es', title: 'DINX Linux — una distro pequeña para ideas grandes', description: 'DINX es un Linux ligero para crear, jugar y dar una segunda vida a ordenadores que todavía tienen mucho que ofrecer.', nav: { tools: 'Herramientas', screenshots: 'Por dentro', about: 'Por qué DINX', download: 'Descargar DINX' }, eyebrow: 'Linux para quienes crean', heroTitle: 'Menos sistema.\nMás espacio para crear.', heroText: 'DINX es una distro pequeña, rápida y cuidadosamente montada para creativos y jugadores. Sin bloat, sin menús infinitos, sin convertir tu ordenador en un almacén.', primaryCta: 'Descargar la ISO', secondaryCta: 'Conocer las herramientas', releaseLabel: 'Alpha más reciente', releaseVersion: '0.1.0-alpha.17', releaseDate: '19 dic 2026', releaseSize: '1,4 GB · x86_64', releaseNote: 'RediWM como escritorio · dinit · Wayland', releaseCta: 'Descarga directa', trust: ['Código abierto', 'Sin systemd', 'Hecha para durar'], statement: 'Un ordenador antiguo no es basura electrónica. Es materia prima.', statementText: 'DINX nació para demostrar que el hardware olvidado todavía puede abrir espacio a una vida creativa — con una experiencia sencilla para quienes vienen de macOS o Windows.', metrics: [{ value: '01', label: 'escritorio cohesivo, sin capas sobrantes' }, { value: 'dinit', label: 'init simple y controlable' }, { value: '∞', label: 'una segunda vida para tu hardware' }], toolsEyebrow: 'La caja de herramientas', toolsTitle: 'Todo lo que necesitas.\nNada que solo ocupa espacio.', toolsText: 'Cada app entra porque resuelve un problema real. Interfaces simples, paquetes bien elegidos y un escritorio que no exige reaprender a usar un ordenador.', toolsCta: 'Ver todas las herramientas', galleryEyebrow: 'Por dentro de DINX', galleryTitle: 'Un escritorio que te deja trabajar.', galleryText: 'RediWM reúne compositor, shell y herramientas esenciales en un solo flujo. Menos cambios, menos ruido, más atención en lo que haces.', galleryLabels: ['Escritorio', 'Archivos', 'Terminal', 'Ajustes'], originEyebrow: 'La idea detrás', originTitle: 'Antibloat no es estética.\nEs respeto.', originText: 'Respeto por el tiempo de quien usa el sistema. Por la memoria de máquinas modestas. Por los archivos que quedan en tu ordenador. Por la curiosidad de abrir una herramienta y entenderla.', originList: ['Base Artix + dinit', 'Wayland al grano', 'Herramientas para arte, audio y juegos', 'Experiencia traducida a PT-BR, PT-PT y ES'], finalEyebrow: '¿Listo para probar?', finalTitle: 'Dale una segunda vida\na tu ordenador.', finalText: 'Descarga la ISO, grábala en un pendrive y prueba DINX en modo live antes de instalarla.', finalCta: 'Descargar DINX Alpha', finalLink: 'Leer la guía de instalación', footerNote: 'Software alpha público. Haz una copia de seguridad antes de probarlo.', footerLinks: ['GitHub', 'Releases', 'Documentación']
  },
  en: {
    lang: 'en', title: 'DINX Linux — a small distro for big ideas', description: 'DINX is a lean Linux distro for creating, gaming and giving capable old hardware a second life.', nav: { tools: 'Tools', screenshots: 'Inside DINX', about: 'Why DINX', download: 'Download DINX' }, eyebrow: 'Linux for people who make', heroTitle: 'Less system.\nMore room to create.', heroText: 'DINX is a small, fast distro carefully assembled for creatives and gamers. No bloat, no endless menus, no turning your computer into a storage unit.', primaryCta: 'Download the ISO', secondaryCta: 'Explore the tools', releaseLabel: 'Latest alpha', releaseVersion: '0.1.0-alpha.17', releaseDate: '19 Dec 2026', releaseSize: '1.4 GB · x86_64', releaseNote: 'RediWM desktop · dinit · Wayland', releaseCta: 'Direct download', trust: ['Open source', 'No systemd', 'Built to last'], statement: 'An old computer is not e-waste. It is raw material.', statementText: 'DINX was born to prove forgotten hardware can still make room for a creative life — with a simple experience for people coming from macOS or Windows.', metrics: [{ value: '01', label: 'cohesive desktop, no spare layers' }, { value: 'dinit', label: 'simple, controllable init' }, { value: '∞', label: 'a second life for your hardware' }], toolsEyebrow: 'The toolbox', toolsTitle: 'Everything you need.\nNothing that just takes space.', toolsText: 'Every app earns its place by solving a real problem. Simple interfaces, carefully chosen packages and a desktop that does not make you relearn how to use a computer.', toolsCta: 'See every tool', galleryEyebrow: 'Inside DINX', galleryTitle: 'A desktop that gets out of your way.', galleryText: 'RediWM brings compositor, shell and essential tools into one flow. Less switching, less noise, more attention on the thing you are making.', galleryLabels: ['Desktop', 'Files', 'Terminal', 'Settings'], originEyebrow: 'The idea behind it', originTitle: 'Anti-bloat is not an aesthetic.\nIt is respect.', originText: 'Respect for your time. For the memory in modest machines. For the files that stay on your computer. For the curiosity of opening a tool and understanding what it does.', originList: ['Artix + dinit base', 'Wayland without detours', 'Tools for art, audio and games', 'Translated for PT-BR, PT-PT and ES'], finalEyebrow: 'Ready to try it?', finalTitle: 'Give your computer\na second life.', finalText: 'Download the ISO, write it to a USB drive and try DINX live before installing.', finalCta: 'Download DINX Alpha', finalLink: 'Read the installation guide', footerNote: 'Public alpha software. Back up before testing.', footerLinks: ['GitHub', 'Releases', 'Documentation']
  }
} as const;
