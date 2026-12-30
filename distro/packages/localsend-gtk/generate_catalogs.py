#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 DINX Contributors
# SPDX-License-Identifier: Apache-2.0
"""Import the revision-pinned official catalogs and validate GTK additions."""
import json
import re
import sys
from pathlib import Path

PACKAGE = Path(__file__).resolve().parent
UPSTREAM = PACKAGE / "catalogs"

EXTRA_PT = {
    "pt-BR": {
        "Always on top": "Sempre no topo",
        "Not supported on Wayland": "Não compatível com Wayland",
        "LocalSend is a free, open-source app that allows you to securely share files and messages with nearby devices over your local network without needing an internet connection.": "O LocalSend é um aplicativo gratuito e de código aberto que permite compartilhar arquivos e mensagens com dispositivos próximos pela rede local, sem precisar de conexão com a Internet.",
        "This app is available on Android, iOS, macOS, Windows and Linux. You can find all download options on the official homepage.": "Este aplicativo está disponível para Android, iOS, macOS, Windows e Linux. Encontre todas as opções de download no site oficial.",
        "File requests are now accepted automatically from devices in your favorites list.": "As solicitações de arquivos de dispositivos favoritos agora são aceitas automaticamente.",
    },
    "pt-PT": {
        "Always on top": "Sempre no topo",
        "Not supported on Wayland": "Não suportado no Wayland",
        "LocalSend is a free, open-source app that allows you to securely share files and messages with nearby devices over your local network without needing an internet connection.": "O LocalSend é uma aplicação gratuita e de código aberto que permite partilhar ficheiros e mensagens com dispositivos próximos através da rede local, sem necessitar de ligação à Internet.",
        "This app is available on Android, iOS, macOS, Windows and Linux. You can find all download options on the official homepage.": "Esta aplicação está disponível para Android, iOS, macOS, Windows e Linux. Encontre todas as opções de transferência no site oficial.",
        "File requests are now accepted automatically from devices in your favorites list.": "Os pedidos de ficheiros de dispositivos favoritos são agora aceites automaticamente.",
    },
}

GTK_PT_BR = {
"The incoming transfers changed. Review them before canceling.": "As transferências recebidas mudaram. Revise-as antes de cancelar.",
"Show tray icon": "Mostrar ícone na área de notificação",
"Keep receiving after closing the window, even without a tray icon": "Continuar recebendo após fechar a janela, mesmo sem ícone na área de notificação",
"Start in the background, even without a tray icon": "Iniciar em segundo plano, mesmo sem ícone na área de notificação",
"Tray status": "Estado da área de notificação", "Disabled": "Desativado", "Available": "Disponível",
"Unavailable": "Indisponível", "Unavailable on this desktop": "Indisponível neste ambiente de trabalho",
"Connecting to the desktop tray…": "Conectando à área de notificação…", "Preview — no desktop integration started": "Pré-visualização — nenhuma integração com o ambiente de trabalho foi iniciada",
"Could not change startup settings": "Não foi possível alterar as configurações de inicialização",
"Unavailable: {error}": "Indisponível: {error}", "Could not start the desktop tray: {error}": "Não foi possível iniciar a área de notificação: {error}",
"Custom color (#RRGGBB)": "Cor personalizada (#RRGGBB)", "Custom color": "Cor personalizada", "Choose custom color": "Escolher cor personalizada",
"Use a six-digit color such as #009688.": "Use uma cor de seis dígitos, como #009688.", "Automatically accept incoming transfers": "Aceitar transferências recebidas automaticamente",
"Receive PIN (empty to disable)": "PIN de recebimento (vazio para desativar)", "Save received files to": "Salvar arquivos recebidos em",
"Folder saved. Apply network changes to use it.": "Pasta salva. Aplique as alterações de rede para usá-la.",
"Allow anyone with your active link to download the shared files": "Permitir que qualquer pessoa com seu link ativo baixe os arquivos compartilhados",
"Apply changes when no transfer is active. Browser links stop when the receiver is reconfigured.": "Aplique as alterações quando não houver transferências ativas. Os links do navegador param quando o receptor é reconfigurado.",
"Apply network changes": "Aplicar alterações de rede", "Invalid settings": "Configurações inválidas", "Could not save settings": "Não foi possível salvar as configurações",
"Could not save history: {error}": "Não foi possível salvar o histórico: {error}", "Could not load history: {error}": "Não foi possível carregar o histórico: {error}",
"Could not open folder": "Não foi possível abrir a pasta", "History could not be loaded. New entries will be kept for this session only.": "Não foi possível carregar o histórico. Novos itens serão mantidos apenas nesta sessão.",
"History could not be loaded. Repair history.json before changing saved history.": "Não foi possível carregar o histórico. Corrija history.json antes de alterar o histórico salvo.",
"About LocalSend GTK": "Sobre o LocalSend GTK", "Ready to receive": "Pronto para receber", "Starting…": "Iniciando…", "Ready": "Pronto",
"No transfers yet.": "Ainda não há transferências.", "Searching for nearby devices…": "Procurando dispositivos próximos…", "Network information": "Informações de rede",
"Device details and favorite": "Detalhes do dispositivo e favorito", "Favorite saved": "Favorito salvo", "Favorite removed": "Favorito removido", "Edit favorite": "Editar favorito",
"No favorite devices yet.": "Ainda não há dispositivos favoritos.", "Use a port from 1 to 65535.": "Use uma porta de 1 a 65535.", "Encryption (HTTPS)": "Criptografia (HTTPS)",
"HTTP sends without encryption. Use it only when the receiving device has encryption disabled.": "O HTTP envia sem criptografia. Use-o somente quando o dispositivo receptor estiver com a criptografia desativada.",
"Searching local networks…": "Procurando redes locais…", "Connecting…": "Conectando…", "LocalSend": "LocalSend", "OLED": "OLED", "Yaru": "Yaru",
"English": "English", "简体中文": "简体中文", "繁體中文": "繁體中文", "日本語": "日本語", "한국어": "한국어",
"Always on top": "Sempre no topo", "Not supported on Wayland": "Não compatível com Wayland",
"Finish or cancel the current transfer before restarting the server.": "Conclua ou cancele a transferência atual antes de reiniciar o servidor.",
"Total": "Total", "Elapsed: {time}": "Decorrido: {time}", "Remaining: {time}": "Restante: {time}", "Sending": "Enviando", "Failed": "Falhou", "Declined": "Recusado",
"Busy": "Ocupado", "Canceling transfer…": "Cancelando transferência…", "Sending {name}": "Enviando {name}",
"Finished · {sent} of {total} files sent": "Concluído · {sent} de {total} arquivos enviados", "{alias} · {status}": "{alias} · {status}",
"Sending files · {count} recipients": "Enviando arquivos · {count} destinatários",
"Tap each recipient to send. The selection is kept for other recipients.": "Toque em cada destinatário para enviar. A seleção será mantida para os demais destinatários.",
"Cancel all": "Cancelar tudo", "PIN": "PIN", "This connection does not match the encryption saved for that favorite.": "Esta conexão não corresponde à criptografia salva para esse favorito.",
"Wait for LocalSend to finish starting.": "Aguarde o LocalSend terminar de iniciar.", "Finish or cancel the current transfer first.": "Conclua ou cancele primeiro a transferência atual.",
"The sender is not ready.": "O remetente não está pronto.", "No regular files found in this selection.": "Nenhum arquivo comum foi encontrado nesta seleção.",
"Only local folders can be selected.": "Somente pastas locais podem ser selecionadas.", "Only local files can be selected.": "Somente arquivos locais podem ser selecionados.",
"The clipboard or message is empty.": "A área de transferência ou a mensagem está vazia.", "Copy text or files to the clipboard first.": "Copie primeiro o texto ou os arquivos para a área de transferência.",
"Could not read selection": "Não foi possível ler a seleção", "Could not open folder picker": "Não foi possível abrir o seletor de pastas",
"Could not open file picker": "Não foi possível abrir o seletor de arquivos", "Could not read clipboard": "Não foi possível ler a área de transferência",
"Select files": "Selecionar arquivos", "Select folder": "Selecionar pasta", "Edit message": "Editar mensagem", "Remove {name}": "Remover {name}",
"Could not open file": "Não foi possível abrir o arquivo", "Receive files from another device's web browser": "Receber arquivos do navegador de outro dispositivo",
"File transfers": "Transferências de arquivos", "Incoming transfer": "Transferência recebida", "Cancel receiving": "Cancelar recebimento", "Receiving files…": "Recebendo arquivos…",
"Received message": "Mensagem recebida", "Message": "Mensagem", "Save message": "Salvar mensagem", "Copy message": "Copiar mensagem", "Open link": "Abrir link",
"Receive request": "Solicitação de recebimento", "Receive files": "Receber arquivos", "{n} file": "{n} arquivo", "{n} files": "{n} arquivos",
"New files will be saved to this folder.": "Os novos arquivos serão salvos nesta pasta.", "Cancel transfer": "Cancelar transferência", "Allow": "Permitir", "Retry": "Tentar novamente", "Connect": "Conectar",
"Rename": "Renomear", "Remove": "Remover", "IP address": "Endereço IP", "Fingerprint": "Impressão digital", "Favorite name (optional)": "Nome do favorito (opcional)",
"Saved favorite": "Favorito salvo", "Remove favorite": "Remover favorito", "Show details": "Mostrar detalhes", "Clear selection": "Limpar seleção", "Edit selection": "Editar seleção",
"Try again": "Tentar novamente", "Finish receiving": "Concluir recebimento", "Could not start receiving": "Não foi possível iniciar o recebimento",
"Could not stop the server": "Não foi possível parar o servidor", "Could not restart the server": "Não foi possível reiniciar o servidor",
"Could not apply settings": "Não foi possível aplicar as configurações", "Could not save message": "Não foi possível salvar a mensagem", "Could not open link": "Não foi possível abrir o link",
"File name": "Nome do arquivo", "Saved": "Salvo", "Quick save": "Salvamento rápido", "Share via link: auto accept": "Compartilhar por link: aceitar automaticamente",
"Copied to clipboard": "Copiado para a área de transferência", "Copied to clipboard.": "Copiado para a área de transferência.",
"Files: {finished} / {total}": "Arquivos: {finished} / {total}", "Size: {sent} / {total}": "Tamanho: {sent} / {total}", "Files: {n}": "Arquivos: {n}",
"Device details": "Detalhes do dispositivo", "Cancel transfer?": "Cancelar transferência?", "OK": "OK", "Nearby device": "Dispositivo próximo",
"Receiving {name} · {received} / {total}": "Recebendo {name} · {received} / {total}", "Received {name}": "Recebido: {name}", "Minimize to tray": "Minimizar para a área de notificação",
"Example: 192.168.1.123": "Exemplo: 192.168.1.123", "{n} item": "{n} item", "{n} items": "{n} itens", "Canceling incoming transfers…": "Cancelando transferências recebidas…",
"The receiver is not running.": "O receptor não está em execução.", "Incoming transfers canceled. Completed files were kept.": "Transferências recebidas canceladas. Os arquivos concluídos foram mantidos.",
"The previous share is closing. Try again in a moment.": "O compartilhamento anterior está sendo encerrado. Tente novamente em instantes.",
"Allow anyone with the link to download. Requests already waiting still need approval.": "Permitir que qualquer pessoa com o link baixe. As solicitações que já estão aguardando ainda precisam de aprovação.",
"Devices must be on the same network. Keep the link private. Browser transfers use unencrypted HTTP. Closing this dialog stops sharing.": "Os dispositivos precisam estar na mesma rede. Mantenha o link privado. As transferências pelo navegador usam HTTP sem criptografia. Fechar esta caixa de diálogo interrompe o compartilhamento.",
"The sharing service is not running.": "O serviço de compartilhamento não está em execução.", "Served {name}. Check the browser's downloads for completion.": "{name} foi disponibilizado. Verifique os downloads do navegador para confirmar a conclusão.",
"{name}: {error}": "{name}: {error}", "{n} active download · {sent} / {total}": "{n} download ativo · {sent} / {total}", "{n} active downloads · {sent} / {total}": "{n} downloads ativos · {sent} / {total}",
"Download request": "Solicitação de download", "{name} wants to download {n} files · {size}": "{name} quer baixar {n} arquivos · {size}",
"The previous link is closing. Try again in a moment.": "O link anterior está sendo encerrado. Tente novamente em instantes.",
"Devices must be on the same network. Keep the link private. Browser transfers use unencrypted HTTP. You approve each transfer in LocalSend.": "Os dispositivos precisam estar na mesma rede. Mantenha o link privado. As transferências pelo navegador usam HTTP sem criptografia. Você aprova cada transferência no LocalSend.",
"The browser receiver could not be started.": "Não foi possível iniciar o receptor do navegador.", "Scan with the other device's camera": "Escaneie com a câmera do outro dispositivo", "Copy a link below to connect.": "Copie um dos links abaixo para se conectar.",
"Copy browser link": "Copiar link do navegador", "Start the server before receiving via link.": "Inicie o servidor antes de receber por link.", "Start the server before sharing via link.": "Inicie o servidor antes de compartilhar por link.", "Server controls are unavailable.": "Os controles do servidor estão indisponíveis.",
"Troubleshooting": "Solução de problemas", "Launch at startup": "Iniciar na inicialização", "Launch minimized": "Iniciar minimizado",
"Files: {n}\nSize: {size}": "Arquivos: {n}\nTamanho: {size}", "wants to send you a file · {size}": "quer enviar um arquivo · {size}", "wants to send you {n} files · {size}": "quer enviar {n} arquivos · {size}",
"{name} · Accepted": "{name} · Aceito", "Send to {name} ({ip})": "Enviar para {name} ({ip})", "Could not cancel the incoming transfer: {error}": "Não foi possível cancelar a transferência recebida: {error}",
"Could not open the link: {error}": "Não foi possível abrir o link: {error}", "{alias}\nInvalid PIN": "{alias}\nPIN inválido", "Device": "Dispositivo", "Protocol": "Protocolo", "The recipient requires a valid PIN.": "O destinatário exige um PIN válido.",
"Alias: {alias}\nIP: {ip}\nPort: {port}\nProtocol: HTTPS": "Apelido: {alias}\nIP: {ip}\nPorta: {port}\nProtocolo: HTTPS",
"A community GTK4 client for LocalSend.\n\nVersion 0.1.0\nRust · GTK4 · Wayland\n\nInterface and logo based on LocalSend (Apache-2.0). This project is independent of the official LocalSend app.": "Um cliente comunitário GTK4 para o LocalSend.\n\nVersão 0.1.0\nRust · GTK4 · Wayland\n\nInterface e logotipo baseados no LocalSend (Apache-2.0). Este projeto é independente do aplicativo oficial LocalSend.",
"1. Open LocalSend on both devices.\n2. Connect both devices to the same local network.\n3. Allow TCP and UDP port 53317 through your firewall (or the port selected in Settings).\n4. Disable access-point isolation on guest Wi-Fi.\n5. Check that a VPN is not blocking local traffic, then refresh.": "1. Abra o LocalSend nos dois dispositivos.\n2. Conecte os dois dispositivos à mesma rede local.\n3. Permita TCP e UDP na porta 53317 pelo firewall (ou na porta selecionada em Configurações).\n4. Desative o isolamento de ponto de acesso no Wi-Fi para visitantes.\n5. Verifique se uma VPN não está bloqueando o tráfego local e atualize.",
"Compact sidebar on narrow windows": "Barra lateral compacta em janelas estreitas", "Keep the left navigation rail instead of showing a bottom bar": "Manter a barra de navegação à esquerda em vez de mostrar uma barra inferior", "Launch at startup is not available in Flatpak yet": "A inicialização automática ainda não está disponível no Flatpak", "{name} wants to download a file · {size}": "{name} quer baixar um arquivo · {size}"
}

GTK_PT_PT = {
"The incoming transfers changed. Review them before canceling.": "As transferências recebidas foram alteradas. Reveja-as antes de cancelar.",
"Show tray icon": "Mostrar ícone na área de notificação", "Keep receiving after closing the window, even without a tray icon": "Continuar a receber após fechar a janela, mesmo sem ícone na área de notificação",
"Start in the background, even without a tray icon": "Iniciar em segundo plano, mesmo sem ícone na área de notificação", "Tray status": "Estado da área de notificação",
"Disabled": "Desativado", "Available": "Disponível", "Unavailable": "Indisponível", "Unavailable on this desktop": "Indisponível neste ambiente de trabalho",
"Connecting to the desktop tray…": "A ligar à área de notificação…", "Preview — no desktop integration started": "Pré-visualização — não foi iniciada qualquer integração com o ambiente de trabalho",
"Could not change startup settings": "Não foi possível alterar as definições de arranque", "Unavailable: {error}": "Indisponível: {error}", "Could not start the desktop tray: {error}": "Não foi possível iniciar a área de notificação: {error}",
"Custom color (#RRGGBB)": "Cor personalizada (#RRGGBB)", "Custom color": "Cor personalizada", "Choose custom color": "Escolher cor personalizada", "Use a six-digit color such as #009688.": "Utilize uma cor de seis dígitos, como #009688.",
"Automatically accept incoming transfers": "Aceitar automaticamente as transferências recebidas", "Receive PIN (empty to disable)": "PIN de receção (vazio para desativar)", "Save received files to": "Guardar ficheiros recebidos em", "Folder saved. Apply network changes to use it.": "Pasta guardada. Aplique as alterações de rede para a utilizar.",
"Allow anyone with your active link to download the shared files": "Permitir que qualquer pessoa com a sua ligação ativa transfira os ficheiros partilhados", "Apply changes when no transfer is active. Browser links stop when the receiver is reconfigured.": "Aplique as alterações quando não houver transferências ativas. As ligações do navegador param quando o recetor é reconfigurado.",
"Apply network changes": "Aplicar alterações de rede", "Invalid settings": "Definições inválidas", "Could not save settings": "Não foi possível guardar as definições", "Could not save history: {error}": "Não foi possível guardar o histórico: {error}", "Could not load history: {error}": "Não foi possível carregar o histórico: {error}", "Could not open folder": "Não foi possível abrir a pasta",
"History could not be loaded. New entries will be kept for this session only.": "Não foi possível carregar o histórico. As novas entradas serão mantidas apenas nesta sessão.", "History could not be loaded. Repair history.json before changing saved history.": "Não foi possível carregar o histórico. Corrija history.json antes de alterar o histórico guardado.", "About LocalSend GTK": "Acerca do LocalSend GTK", "Ready to receive": "Pronto para receber", "Starting…": "A iniciar…", "Ready": "Pronto", "No transfers yet.": "Ainda não existem transferências.",
"Searching for nearby devices…": "À procura de dispositivos próximos…", "Network information": "Informações de rede", "Device details and favorite": "Detalhes do dispositivo e favorito", "Favorite saved": "Favorito guardado", "Favorite removed": "Favorito removido", "Edit favorite": "Editar favorito", "No favorite devices yet.": "Ainda não existem dispositivos favoritos.", "Use a port from 1 to 65535.": "Utilize uma porta entre 1 e 65535.",
"Encryption (HTTPS)": "Encriptação (HTTPS)", "HTTP sends without encryption. Use it only when the receiving device has encryption disabled.": "O HTTP envia sem encriptação. Utilize-o apenas quando o dispositivo recetor tiver a encriptação desativada.", "Searching local networks…": "À procura de redes locais…", "Connecting…": "A ligar…", "LocalSend": "LocalSend", "OLED": "OLED", "Yaru": "Yaru", "English": "English", "简体中文": "简体中文", "繁體中文": "繁體中文", "日本語": "日本語", "한국어": "한국어", "Always on top": "Sempre no topo", "Not supported on Wayland": "Não suportado no Wayland",
"Finish or cancel the current transfer before restarting the server.": "Conclua ou cancele a transferência atual antes de reiniciar o servidor.", "Total": "Total", "Elapsed: {time}": "Decorrido: {time}", "Remaining: {time}": "Restante: {time}", "Sending": "A enviar", "Failed": "Falhou", "Declined": "Recusado", "Busy": "Ocupado", "Canceling transfer…": "A cancelar a transferência…", "Sending {name}": "A enviar {name}",
"Finished · {sent} of {total} files sent": "Concluído · {sent} de {total} ficheiros enviados", "{alias} · {status}": "{alias} · {status}", "Sending files · {count} recipients": "A enviar ficheiros · {count} destinatários", "Tap each recipient to send. The selection is kept for other recipients.": "Toque em cada destinatário para enviar. A seleção é mantida para os restantes destinatários.", "Cancel all": "Cancelar tudo", "PIN": "PIN", "This connection does not match the encryption saved for that favorite.": "Esta ligação não corresponde à encriptação guardada para esse favorito.",
"Wait for LocalSend to finish starting.": "Aguarde que o LocalSend termine de iniciar.", "Finish or cancel the current transfer first.": "Conclua ou cancele primeiro a transferência atual.", "The sender is not ready.": "O remetente não está preparado.", "No regular files found in this selection.": "Não foram encontrados ficheiros normais nesta seleção.", "Only local folders can be selected.": "Só podem ser selecionadas pastas locais.", "Only local files can be selected.": "Só podem ser selecionados ficheiros locais.", "The clipboard or message is empty.": "A área de transferência ou a mensagem está vazia.", "Copy text or files to the clipboard first.": "Copie primeiro texto ou ficheiros para a área de transferência.",
"Could not read selection": "Não foi possível ler a seleção", "Could not open folder picker": "Não foi possível abrir o seletor de pastas", "Could not open file picker": "Não foi possível abrir o seletor de ficheiros", "Could not read clipboard": "Não foi possível ler a área de transferência", "Select files": "Selecionar ficheiros", "Select folder": "Selecionar pasta", "Edit message": "Editar mensagem", "Remove {name}": "Remover {name}", "Could not open file": "Não foi possível abrir o ficheiro", "Receive files from another device's web browser": "Receber ficheiros do navegador de outro dispositivo", "File transfers": "Transferências de ficheiros", "Incoming transfer": "Transferência recebida", "Cancel receiving": "Cancelar receção", "Receiving files…": "A receber ficheiros…", "Received message": "Mensagem recebida", "Message": "Mensagem", "Save message": "Guardar mensagem", "Copy message": "Copiar mensagem", "Open link": "Abrir ligação", "Receive request": "Pedido de receção", "Receive files": "Receber ficheiros", "{n} file": "{n} ficheiro", "{n} files": "{n} ficheiros", "New files will be saved to this folder.": "Os novos ficheiros serão guardados nesta pasta.", "Cancel transfer": "Cancelar transferência", "Allow": "Permitir", "Retry": "Tentar novamente", "Connect": "Ligar", "Rename": "Mudar o nome", "Remove": "Remover", "IP address": "Endereço IP", "Fingerprint": "Impressão digital", "Favorite name (optional)": "Nome do favorito (opcional)", "Saved favorite": "Favorito guardado", "Remove favorite": "Remover favorito", "Show details": "Mostrar detalhes", "Clear selection": "Limpar seleção", "Edit selection": "Editar seleção", "Try again": "Tentar novamente", "Finish receiving": "Concluir receção", "Could not start receiving": "Não foi possível iniciar a receção", "Could not stop the server": "Não foi possível parar o servidor", "Could not restart the server": "Não foi possível reiniciar o servidor", "Could not apply settings": "Não foi possível aplicar as definições", "Could not save message": "Não foi possível guardar a mensagem", "Could not open link": "Não foi possível abrir a ligação", "File name": "Nome do ficheiro", "Saved": "Guardado", "Quick save": "Guardar rapidamente", "Share via link: auto accept": "Partilhar por ligação: aceitar automaticamente", "Copied to clipboard": "Copiado para a área de transferência", "Copied to clipboard.": "Copiado para a área de transferência.", "Files: {finished} / {total}": "Ficheiros: {finished} / {total}", "Size: {sent} / {total}": "Tamanho: {sent} / {total}", "Files: {n}": "Ficheiros: {n}", "Device details": "Detalhes do dispositivo", "Cancel transfer?": "Cancelar transferência?", "OK": "OK", "Nearby device": "Dispositivo próximo", "Receiving {name} · {received} / {total}": "A receber {name} · {received} / {total}", "Received {name}": "Recebido {name}", "Minimize to tray": "Minimizar para a área de notificação", "Example: 192.168.1.123": "Exemplo: 192.168.1.123", "{n} item": "{n} item", "{n} items": "{n} itens", "Canceling incoming transfers…": "A cancelar transferências recebidas…", "The receiver is not running.": "O recetor não está em execução.", "Incoming transfers canceled. Completed files were kept.": "As transferências recebidas foram canceladas. Os ficheiros concluídos foram mantidos.", "The previous share is closing. Try again in a moment.": "A partilha anterior está a terminar. Tente novamente dentro de momentos.", "Allow anyone with the link to download. Requests already waiting still need approval.": "Permitir que qualquer pessoa com a ligação transfira. Os pedidos que já aguardam continuam a precisar de aprovação.", "Devices must be on the same network. Keep the link private. Browser transfers use unencrypted HTTP. Closing this dialog stops sharing.": "Os dispositivos têm de estar na mesma rede. Mantenha a ligação privada. As transferências pelo navegador usam HTTP sem encriptação. Fechar esta caixa de diálogo interrompe a partilha.", "The sharing service is not running.": "O serviço de partilha não está em execução.", "Served {name}. Check the browser's downloads for completion.": "{name} disponibilizado. Verifique as transferências do navegador para confirmar a conclusão.", "{name}: {error}": "{name}: {error}", "{n} active download · {sent} / {total}": "{n} transferência ativa · {sent} / {total}", "{n} active downloads · {sent} / {total}": "{n} transferências ativas · {sent} / {total}", "Download request": "Pedido de transferência", "{name} wants to download {n} files · {size}": "{name} pretende transferir {n} ficheiros · {size}", "The previous link is closing. Try again in a moment.": "A ligação anterior está a terminar. Tente novamente dentro de momentos.", "Devices must be on the same network. Keep the link private. Browser transfers use unencrypted HTTP. You approve each transfer in LocalSend.": "Os dispositivos têm de estar na mesma rede. Mantenha a ligação privada. As transferências pelo navegador usam HTTP sem encriptação. Aprova cada transferência no LocalSend.", "The browser receiver could not be started.": "Não foi possível iniciar o recetor do navegador.", "Scan with the other device's camera": "Leia com a câmara do outro dispositivo", "Copy a link below to connect.": "Copie uma ligação abaixo para se ligar.", "Copy browser link": "Copiar ligação do navegador", "Start the server before receiving via link.": "Inicie o servidor antes de receber por ligação.", "Start the server before sharing via link.": "Inicie o servidor antes de partilhar por ligação.", "Server controls are unavailable.": "Os controlos do servidor estão indisponíveis.", "Troubleshooting": "Resolução de problemas", "Launch at startup": "Iniciar no arranque", "Launch minimized": "Iniciar minimizado", "Files: {n}\nSize: {size}": "Ficheiros: {n}\nTamanho: {size}", "wants to send you a file · {size}": "pretende enviar-lhe um ficheiro · {size}", "wants to send you {n} files · {size}": "pretende enviar-lhe {n} ficheiros · {size}", "{name} · Accepted": "{name} · Aceite", "Send to {name} ({ip})": "Enviar para {name} ({ip})", "Could not cancel the incoming transfer: {error}": "Não foi possível cancelar a transferência recebida: {error}", "Could not open the link: {error}": "Não foi possível abrir a ligação: {error}", "{alias}\nInvalid PIN": "{alias}\nPIN inválido", "Device": "Dispositivo", "Protocol": "Protocolo", "The recipient requires a valid PIN.": "O destinatário exige um PIN válido.", "Alias: {alias}\nIP: {ip}\nPort: {port}\nProtocol: HTTPS": "Nome: {alias}\nIP: {ip}\nPorta: {port}\nProtocolo: HTTPS", "A community GTK4 client for LocalSend.\n\nVersion 0.1.0\nRust · GTK4 · Wayland\n\nInterface and logo based on LocalSend (Apache-2.0). This project is independent of the official LocalSend app.": "Um cliente comunitário GTK4 para o LocalSend.\n\nVersão 0.1.0\nRust · GTK4 · Wayland\n\nInterface e logótipo baseados no LocalSend (Apache-2.0). Este projeto é independente da aplicação oficial LocalSend.", "1. Open LocalSend on both devices.\n2. Connect both devices to the same local network.\n3. Allow TCP and UDP port 53317 through your firewall (or the port selected in Settings).\n4. Disable access-point isolation on guest Wi-Fi.\n5. Check that a VPN is not blocking local traffic, then refresh.": "1. Abra o LocalSend nos dois dispositivos.\n2. Ligue ambos os dispositivos à mesma rede local.\n3. Permita TCP e UDP na porta 53317 na firewall (ou na porta selecionada nas Definições).\n4. Desative o isolamento do ponto de acesso no Wi-Fi de convidados.\n5. Verifique se uma VPN está a bloquear o tráfego local e atualize.", "Compact sidebar on narrow windows": "Barra lateral compacta em janelas estreitas", "Keep the left navigation rail instead of showing a bottom bar": "Manter a barra de navegação à esquerda em vez de mostrar uma barra inferior", "Launch at startup is not available in Flatpak yet": "O arranque automático ainda não está disponível no Flatpak", "{name} wants to download a file · {size}": "{name} pretende transferir um ficheiro · {size}"
}


def flatten(value, prefix="", out=None):
    out = {} if out is None else out
    if isinstance(value, str):
        out[prefix] = value
    elif isinstance(value, dict):
        for key, child in value.items():
            if key.startswith("@") or key.startswith("aliasGenerator") or key == "whatsNewPage":
                continue
            name = key.split("(", 1)[0]
            flatten(child, f"{prefix}.{name}" if prefix else name, out)
    return out


def resolve(catalog, key, seen=None):
    seen = set() if seen is None else seen
    if key in seen:
        return None
    seen.add(key)
    value = catalog.get(key)
    if isinstance(value, str) and value.startswith("@:"):
        if not re.fullmatch(r"@:[\w.]+", value):
            return None
        ref = value[2:]
        if ref.startswith("."):
            ref = key.rsplit(".", 1)[0] + ref
        return resolve(catalog, ref, seen)
    return value


def placeholders(text):
    return sorted(re.findall(r"\{([^{}]+)\}", text))


def patch_locale_support(source):
    path = source / "src/i18n.rs"
    text = path.read_text()
    replacements = [
        ('''    #[serde(rename = "ru")]
    Ru,
}''', '''    #[serde(rename = "ru")]
    Ru,
    #[serde(rename = "pt-BR", alias = "pt_BR")]
    PtBr,
    #[serde(rename = "pt-PT", alias = "pt_PT")]
    PtPt,
}'''),
        ("pub const ALL: [Self; 10] = [", "pub const ALL: [Self; 12] = ["),
        ('''        Self::Ru,
    ];''', '''        Self::Ru,
        Self::PtBr,
        Self::PtPt,
    ];'''),
        ('''            Self::Ru => "Русский",
''', '''            Self::Ru => "Русский",
            Self::PtBr => "Português (Brasil)",
            Self::PtPt => "Português (Portugal)",
'''),
        ('''            "ru" => Some(Self::Ru),
''', '''            "ru" => Some(Self::Ru),
            "pt" if parts.contains(&"br") => Some(Self::PtBr),
            "pt" => Some(Self::PtPt),
'''),
        ('''fn catalogs() -> &'static [Catalog; 9] {
    static CATALOGS: OnceLock<[Catalog; 9]> = OnceLock::new();''', '''fn catalogs() -> &'static [Catalog; 11] {
    static CATALOGS: OnceLock<[Catalog; 11]> = OnceLock::new();'''),
        ('''                include_str!("../assets/i18n/gtk-ru.json"),
            ),
''', '''                include_str!("../assets/i18n/gtk-ru.json"),
            ),
            (
                include_str!("../assets/i18n/pt-BR.json"),
                include_str!("../assets/i18n/gtk-pt-BR.json"),
            ),
            (
                include_str!("../assets/i18n/pt-PT.json"),
                include_str!("../assets/i18n/gtk-pt-PT.json"),
            ),
'''),
        ('''        Locale::Ru => 8,
''', '''        Locale::Ru => 8,
        Locale::PtBr => 9,
        Locale::PtPt => 10,
'''),
        ('''            ("ru_RU.UTF-8", Locale::Ru),
''', '''            ("ru_RU.UTF-8", Locale::Ru),
            ("pt_BR.UTF-8", Locale::PtBr),
            ("pt-PT", Locale::PtPt),
            ("pt", Locale::PtPt),
'''),
        ('''        assert_eq!(translate(Locale::Ru, "Receive"), "Получить");
''', '''        assert_eq!(translate(Locale::Ru, "Receive"), "Получить");
        assert_eq!(translate(Locale::PtBr, "Receive"), "Receber");
        assert_eq!(translate(Locale::PtPt, "Receive"), "Receber");
        assert_eq!(
            translate(Locale::PtBr, "Receive PIN (empty to disable)"),
            "PIN de recebimento (vazio para desativar)"
        );
        assert_eq!(
            translate(Locale::PtPt, "Receive PIN (empty to disable)"),
            "PIN de receção (vazio para desativar)"
        );
'''),
    ]
    for before, after in replacements:
        if text.count(before) != 1:
            raise ValueError(f"source patch anchor count was {text.count(before)}: {before!r}")
        text = text.replace(before, after, 1)
    path.write_text(text)

    # The app records current_exe() in its autostart entry. In the packaged
    # layout that bypasses the locale wrapper, so a resident instance ignores
    # the first-run language even when launched from the desktop entry later.
    desktop = source / "src/desktop.rs"
    text = desktop.read_text()
    before = "        Some(std::env::current_exe()?)"
    after = """        Some(if Path::new("/usr/bin/localsend-gtk").is_file() {
            PathBuf::from("/usr/bin/localsend-gtk")
        } else {
            std::env::current_exe()?
        })"""
    if text.count(before) != 1:
        raise ValueError(f"autostart patch anchor count was {text.count(before)}")
    desktop.write_text(text.replace(before, after, 1))


def generate(source):
    patch_locale_support(source)
    assets = source / "assets/i18n"
    english = flatten(json.loads((UPSTREAM / "en-upstream.json").read_text()))
    targets = {"pt-BR": flatten(json.loads((UPSTREAM / "pt-BR-upstream.json").read_text())),
               "pt-PT": flatten(json.loads((UPSTREAM / "pt-PT-upstream.json").read_text()))}
    # Use the exact English-key inventory embedded by the pinned client.
    source_keys = json.loads((assets / "en.json").read_text())
    for locale, translated in targets.items():
        out = {}
        for text in source_keys:
            match = next((key for key, value in english.items() if value == text), None)
            result = resolve(translated, match) if match else None
            if not isinstance(result, str) or placeholders(result) != placeholders(text):
                result = EXTRA_PT[locale].get(text, result)
            if not isinstance(result, str) or placeholders(result) != placeholders(text):
                raise ValueError(f"{locale}: missing/incompatible official translation: {text!r}")
            out[text] = result
        (assets / f"{locale}.json").write_text(json.dumps(out, ensure_ascii=False, indent=2) + "\n")
    english_gtk = json.loads((assets / "gtk-en.json").read_text())
    for locale, mapping in (("pt-BR", GTK_PT_BR), ("pt-PT", GTK_PT_PT)):
        if set(mapping) != set(english_gtk):
            raise ValueError(f"{locale}: GTK keys differ (missing={set(english_gtk)-set(mapping)}, extra={set(mapping)-set(english_gtk)})")
        for key, value in mapping.items():
            if placeholders(key) != placeholders(value):
                raise ValueError(f"{locale}: placeholder mismatch for {key!r}")
        (assets / f"gtk-{locale}.json").write_text(json.dumps(mapping, ensure_ascii=False, indent=2) + "\n")

if __name__ == "__main__":
    if len(sys.argv) != 2:
        raise SystemExit("usage: generate_catalogs.py SOURCE_DIR")
    generate(Path(sys.argv[1]))
