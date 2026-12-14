# Can Desktop

<p align="center">
  <img src="assets/brand/can-emblem.png" alt="Logo da Can: uma lata aberta, desenhada em linhas brancas sobre um círculo roxo" width="120">
</p>

A **Can Desktop** é a versão para Windows da [Can](https://github.com/Wesley-Sousa-Dev/can), uma loja e biblioteca de jogos inspirada na Steam, desenvolvida em Dart com Flutter. Assim como a versão web, ela consome a [Can Games API](https://github.com/Ana72Lu/can-api), que reúne as ofertas da [CheapShark](https://www.cheapshark.com/api) e os dados da [Steam Store](https://store.steampowered.com/api), e apresenta o catálogo com preços em reais, pesquisa, filtros por gênero e uma página de detalhes para cada jogo.

Além da navegação pelo catálogo, o aplicativo oferece cadastro e autenticação de usuários, lista de desejos, carrinho, finalização simulada de compras e uma biblioteca em que os jogos adquiridos podem ser instalados e abertos no computador. A interface segue o mesmo manual de identidade visual da versão web, de fundo escuro, e mantém o nível AA da WCAG. O aplicativo é distribuído por um instalador próprio, feito com o Inno Setup.

🔗 **Versão web:** [https://can.arisesystem.com.br/](https://can.arisesystem.com.br/)

---

## 🎮 Funcionalidades

- Vitrine da loja com recomendados em carrossel, ofertas especiais, atalhos por gênero e abas de catálogo (Todos os preços, Até R$ 20 e De R$ 20 a R$ 50).
- Pesquisa de jogos com sugestões durante a digitação e página de resultados com ordenação e filtros por preço, promoção e gênero.
- Páginas de gênero com títulos populares, os recortes Tudo, Mais recentes, Mais bem avaliados, Maiores descontos e Menor preço, pesquisa na lista e filtros.
- Página de detalhes de cada jogo, com galeria de capturas de tela, descrição, data de lançamento, análises, requisitos por plataforma (Windows, macOS e Linux), idiomas, recursos (inclusive os de acessibilidade), classificação indicativa e jogos semelhantes.
- Cadastro, login, logout, edição do perfil e exclusão da conta.
- Lista de desejos com pesquisa, filtros, ordenação e reordenação por arraste ou pelas setas do teclado.
- Carrinho e finalização simulada da compra em três etapas (carrinho, pagamento e confirmação), com cinco formas de pagamento e totais separados por moeda.
- Biblioteca com os jogos adquiridos, em grade ou em lista, com pesquisa, filtro e ordenação. Cada jogo pode ser **instalado**, com barra de progresso e opção de cancelar, **aberto** pelo botão "Jogar" e **desinstalado**. Os jogos adicionados na última semana e ainda não executados recebem o selo "Novo".
- Barra de título própria, com voltar, avançar, o título da tela e os botões de minimizar, maximizar e fechar. Também é possível voltar e avançar com Alt + ← e Alt + → e com os botões laterais do mouse.
- Validação dos formulários, tratamento das respostas e dos erros da API e estados de carregamento.

---

## 🛠️ Tecnologias

| Tecnologia | Utilização |
|---|---|
| Flutter 3.44 e Dart 3.12 | Interface e lógica do aplicativo, compilado para Windows |
| `window_manager` | Janela sem a barra de título nativa, tamanho mínimo, título e controles da janela |
| `go_router` | Rotas com os mesmos caminhos da versão web (`/games/:id`, `/genres/:id`...) |
| `flutter_bloc` | Estado da interface (cubits) |
| `get_it` | Raiz de composição: liga as abstrações às implementações |
| `dio` | Cliente HTTP da Can Games API, inclusive o download dos jogos |
| `flutter_secure_storage` | Token da sessão cifrado pela DPAPI do Windows |
| `cached_network_image` | Imagens da Steam com cache em disco |
| `archive` e `crypto` | Extração dos pacotes dos jogos e conferência do SHA-256 |
| `lucide_icons_flutter` | Os mesmos ícones lineares da versão web (Lucide) |
| `path_drawing` | Ícones preenchidos e a ilustração das telas de login e cadastro, a partir dos caminhos SVG da versão web |
| `intl` e `flutter_localizations` | Datas, moeda e calendário em português |
| `equatable` | Igualdade por valor nas entidades e nos estados |
| `flutter_test`, `bloc_test` e `mocktail` | Testes do domínio, dos dados, dos cubits e da acessibilidade |
| Inno Setup 6.7 | Instalador do aplicativo para Windows |
| Can Games API | Dados dos jogos, contas, carrinho, lista de desejos, biblioteca, pedidos e pacotes de instalação |

---

## 📁 Estrutura do projeto

```text
can-desktop/
├── assets/
│   ├── brand/                  # Emblema da Can
│   └── fonts/                  # Rajdhani e Roboto, com as licenças OFL
├── installer/
│   ├── images/                 # Imagens do instalador, em cinco escalas de tela
│   ├── tools/                  # Script que gera as imagens a partir do emblema e das fontes
│   └── can-setup.iss           # Script do instalador (Inno Setup)
├── lib/
│   ├── app/                    # Composição (get_it), rotas (go_router) e janela (window_manager)
│   ├── core/                   # Configuração, erros e formatação de texto, datas e moeda
│   ├── data/                   # Cliente da API, token, modelos, mapeadores e repositórios
│   ├── domain/
│   │   ├── entities/           # Jogo, conta, coleções, pedido e instalação
│   │   ├── repositories/       # Contratos implementados pela camada de dados
│   │   ├── rules/              # Regras de negócio: preços, filtros, ordenação e validação
│   │   └── usecases/           # Casos de uso, um por operação
│   ├── presentation/
│   │   ├── navigation/         # Rotas, histórico de navegação e título da janela
│   │   ├── pages/              # Uma pasta por tela
│   │   ├── platform/           # Abstração da janela (DesktopWindow)
│   │   ├── state/              # Cubits e formulário validado
│   │   ├── theme/              # Tokens do manual: cores, tipografia, sombras e medidas
│   │   └── widgets/            # Componentes reutilizáveis
│   └── main.dart
├── test/
│   ├── accessibility/          # Alvos, contraste, teclado e leitor de tela em todas as telas
│   ├── core/                   # Formatação
│   ├── data/                   # Mapeador da API e instalação dos jogos
│   ├── domain/                 # Regras de negócio
│   └── presentation/           # Cubits
├── windows/                    # Projeto do Windows: ícone, metadados, janela e DLLs do Visual C++
├── analysis_options.yaml       # Regras de análise e formatação (120 colunas)
└── pubspec.yaml                # Dependências e versão do aplicativo
```

---

## 🏗️ Arquitetura e Integrações

A Can Games API consulta duas fontes externas e combina os dados recebidos. O aplicativo consome os dados da API e, na biblioteca, baixa dela os pacotes dos jogos:

```mermaid
graph TD
    CS["<b>CheapShark API</b><br/>Ofertas e preços dos jogos"] --> API["<b>Can Games API</b><br/>Node.js + Express"]
    SS["<b>Steam Store API</b><br/>Detalhes dos jogos"] --> API
    REL["<b>Release do GitHub</b><br/>Pacote do jogo (.zip)"] -->|build da imagem| API
    API --> APP["<b>Can Desktop</b><br/>Flutter para Windows"]
    APP -->|instala e abre| PC["<b>Computador</b><br/>%LOCALAPPDATA%\Can\Jogos"]
```

- **Endereço da API:** o endereço de produção (`https://api-can.arisesystem.com.br/api`) é gravado no executável, em `lib/core/config/app_config.dart`. Quem recebe o aplicativo instalado não precisa configurar nada.
- **Cache:** as listas de jogos ficam em memória por 10 minutos, como o cache do servidor da versão web, e as imagens da Steam ficam em cache no disco.
- **Jogos instaláveis:** os jogos da loja não têm pacotes de verdade, então todo jogo comprado instala o mesmo jogo de demonstração, o [Mindustry](https://github.com/Anuken/Mindustry), criado por **Anuken** e distribuído sob a licença GPL v3. A API entrega o `.zip` apenas a quem comprou o jogo. O aplicativo confere o SHA-256 do download, extrai os arquivos em `%LOCALAPPDATA%\Can\Jogos` fora da thread da interface e abre o executável em um processo separado.

### Autenticação, armazenamento e memória

- **Login:** `POST /api/sessions` devolve um token JWT, válido por 7 dias na configuração padrão da API. O aplicativo envia esse token no cabeçalho `Authorization: Bearer <token>` em todas as rotas da conta. Depois do cadastro (`POST /api/users`), o aplicativo faz o login automaticamente.
- **Token no computador:** o token fica no `flutter_secure_storage`, que no Windows o cifra com a DPAPI, ligada à conta do usuário. Outra conta do Windows não consegue lê-lo, e a senha nunca é guardada pelo aplicativo.
- **Ao abrir o aplicativo:** `GET /api/users/me` confirma o token salvo e restaura a sessão. Se a API recusar o token, ele é apagado. Se a API estiver fora do ar, o token é mantido para a próxima tentativa.
- **Ao sair da conta:** o token é apagado do computador na hora, e `DELETE /api/sessions` o invalida também na API.
- **Sem banco de dados:** a Can Games API guarda contas, sessões, carrinhos, listas de desejos, bibliotecas e pedidos na memória do servidor, sem banco de dados. Quando a API reinicia, inclusive a cada nova implantação, esses dados são perdidos. O token salvo deixa de valer, a API responde `401`, e o aplicativo encerra a sessão e passa a mostrar o convite para entrar. Nesse caso, é preciso criar a conta de novo. Os detalhes estão no [README da API](https://github.com/Ana72Lu/can-api#readme).
- **O que fica no computador:** apenas o token, o cache das imagens da Steam e os jogos instalados. O carrinho, a lista de desejos e a biblioteca vêm sempre da API, e as listas de jogos ficam em cache na memória do aplicativo por 10 minutos.

### Camadas

O código segue a arquitetura limpa, com as dependências sempre apontando para o domínio:

```mermaid
graph LR
    APP["app<br/>composição, rotas e janela"] --> PRES["presentation<br/>telas, widgets e cubits"]
    APP --> DATA["data<br/>API, token e mapeadores"]
    PRES --> DOMAIN["domain<br/>entidades, regras e casos de uso"]
    DATA --> DOMAIN
    DOMAIN --> CORE["core<br/>erros e formatação"]
```

| Camada | Pasta | Responsabilidade |
|---|---|---|
| Núcleo | `lib/core/` | Configuração, `AppException` e formatação de texto, datas e moeda. |
| Domínio | `lib/domain/` | Entidades, contratos dos repositórios, regras de negócio puras e casos de uso. Não conhece o Flutter, o Dio nem a API. |
| Dados | `lib/data/` | Cliente da API, armazenamento do token, modelos e mapeadores da API e implementações dos repositórios. |
| Apresentação | `lib/presentation/` | Tema, telas, widgets, cubits e navegação. Acessa o domínio apenas pelos casos de uso. |
| App | `lib/app/` | Raiz de composição, rotas e configuração da janela. É o único ponto que conhece as implementações concretas. |

As telas não acessam a API diretamente: todas as requisições passam pelos repositórios de `lib/data/`. O `CanApiClient` monta as requisições, envia o token e converte qualquer falha em um `AppException`, com a mensagem retornada pela própria API.

---

## 🔄 Mudanças em relação à versão web

As telas, o manual de identidade visual e as regras de negócio são os mesmos da versão web. Os detalhes do design, da acessibilidade, das telas e dos formulários estão no [README da Can](https://github.com/Wesley-Sousa-Dev/can#readme). As diferenças estão resumidas abaixo:

| Aspecto | Versão web (`can`) | Can Desktop |
|---|---|---|
| Tecnologia | Next.js 16, React 19, TypeScript e Tailwind CSS, com páginas renderizadas no servidor. | Flutter e Dart, com o aplicativo compilado para Windows. |
| Arquitetura | Três camadas: apresentação, negócio e dados. | Arquitetura limpa, em cinco camadas, com casos de uso e repositórios. |
| Estado | Hooks do React. | Cubits do `flutter_bloc`. |
| Design | Tokens do manual em `globals.css`, com fontes carregadas pelo `next/font`. | Os mesmos tokens em `lib/presentation/theme/`, com as fontes embutidas no aplicativo. |
| Janela e layout | Layout pensado primeiro para o celular, a partir de 320 px, com menu para dispositivos móveis. | Janela de no mínimo 800 × 600, sem o layout de celular, com barra de título própria e o cabeçalho fixo no topo. |
| Navegação | Endereço e histórico do navegador. | `go_router` com os mesmos caminhos, voltar e avançar na barra de título, Alt + ← / Alt + → e botões laterais do mouse. |
| Acessibilidade | WCAG 2.2 AA, verificada com o Lighthouse e o axe-core. | WCAG 2.2 AA, verificada por testes automatizados e pelo Narrador do Windows. Os testes conferem o nome e o tamanho mínimo de 44 px dos controles em todas as telas, com a janela de 1366 px e de 800 px e com o texto a 200%, além do contraste das cores do manual. Mantém o link "Pular para o conteúdo principal" e o anúncio da troca de tela. |
| Consumo da API | `fetch`, com o endereço definido em `NEXT_PUBLIC_API_URL`. O CORS precisa liberar a origem do site. | Dio, com o endereço gravado no executável. Não há CORS, porque o aplicativo não roda em um navegador. |
| Formato da API | Formato anterior da API. | Formato atual, com os campos novos e sem `unitsSold` e `isFeatured`. Os detalhes estão em [Campos da API usados só no desktop](#campos-da-api-usados-só-no-desktop). |
| Vitrine da loja | Carrossel "Destaques e recomendados" e aba "Recomendados". | Carrossel "Recomendados" e aba "Todos os preços". A API não indica destaques nem vendas (deixou de enviar `isFeatured` e `unitsSold`), então não há "Mais vendidos". |
| Textos | "Marcadores populares", "Marcadores" e "No carrinho: ver carrinho". | "Categorias", porque os dados são os gêneros e as categorias da Steam, e não os marcadores votados pelos jogadores. Os links ficaram "Ver carrinho" e "Ver biblioteca", e os jogos sem preço mostram sempre "Preço indisponível". |
| Sessão | Token salvo no `localStorage` do navegador. | Token cifrado pela DPAPI do Windows. |
| Botão "Jogar" | Registra a data da última execução. | Instala o jogo, abre o executável e registra a execução. |
| Distribuição | Contêineres Docker publicados pelo Cloudflare Tunnel. | Instalador `.exe` gerado pelo Inno Setup. |

### Campos da API usados só no desktop

Depois da versão web, a Can Games API corrigiu dois problemas encontrados durante o desenvolvimento do site, ganhou campos novos e deixou de enviar `unitsSold` (vendas) e `isFeatured` (destaques), que eram dados locais. O desktop já usa o formato atual:

| Campo ou rota | Uso no desktop |
|---|---|
| `releaseDate` e `reviewSummary` | Data de lançamento e análises na página do jogo, na cápsula ampliada e nas listas, além das ordenações por lançamento e por análises (como os recortes "Mais recentes" e "Mais bem avaliados" dos gêneros). A versão web deixou de exibi-las porque, na época, 40 dos 60 jogos chegavam sem data (a API não entendia as datas da Steam em português, como "25 out. 2005") e `GET /api/games/:id` não trazia as análises. A API corrigiu os dois casos: hoje todos os jogos da lista chegam com a data e as análises, inclusive na página de cada jogo. |
| `genres` com o id da Steam (`{"id": "1", "name": "Ação"}`) e o filtro `?genre=1` | Os seis gêneros da Can são ligados aos ids da Steam; os demais gêneros da Steam ficam de fora. |
| `price.currency` e `totalsByCurrency` | Jogos sem preço em reais aparecem em dólar ("US$") e podem ser comprados. O carrinho, o pagamento e o pedido somam cada moeda separadamente. |
| `minimumWindowsRequirements`, `recommendedMacRequirements` e os demais requisitos por plataforma | Requisitos em abas, uma para cada plataforma informada (Windows, macOS e Linux). |
| `features` e `accessibilityFeatures` como ids (`full-controller-support`, `subtitle-options`...) | Recursos e recursos de acessibilidade, com os nomes da Can. |
| `languages` com interface e legendas nulas | A tabela de idiomas mostra apenas as colunas que a Steam informa. |
| `ageRating` com "l" minúsculo para Livre e a faixa de 6 anos | Classificação indicativa do DEJUS, com a faixa criada pela Portaria MJSP nº 1.048/2025. |
| `GET /api/library/packages` e `GET /api/library/:gameId/package` | Instalação dos jogos da biblioteca. |

---

## ✅ Requisitos mínimos

| Requisito | Como foi atendido |
|---|---|
| 3 telas ou painéis, com navegação, identificação dos campos e padronização visual | 12 telas (loja, busca, gênero, jogo, entrar, criar conta, perfil, lista de desejos, carrinho, pagamento, biblioteca e página não encontrada), com rotas do `go_router` e histórico de navegação. Todos os campos têm rótulo visível, e as telas usam apenas os tokens do manual. |
| 3 interações além da navegação | Pesquisa com sugestões, filtros e ordenação, seleção de jogos para o carrinho e a lista de desejos, reordenação da lista, edição do perfil, confirmação da exclusão da conta e da desinstalação de um jogo, e instalação dos jogos. |
| Formulário com 5 ou mais campos e 2 regras adicionais, com erros indicados | Cadastro com 6 campos obrigatórios. Regras de tamanho (apelido de 3 a 20 caracteres e senha com pelo menos 8), formato (e-mail e apelido) e intervalo (idade mínima de 13 anos). Cada erro aparece junto ao campo e em um resumo no topo. As regras estão em `lib/domain/rules/account_validation.dart`. |
| GET e pelo menos duas entre POST, PUT, PATCH e DELETE | `GET` (catálogo, jogo, coleções, perfil e pacotes), `POST` (cadastro, login, carrinho, lista de desejos e pedido), `PATCH` (perfil, ordem da lista e última execução) e `DELETE` (carrinho, lista de desejos, sessão e conta). |
| Indicações de carregamento, sucesso e erro, com uma falha de comunicação | "Carregando..." enquanto a API responde, mensagens de confirmação e a mensagem de erro da própria API. Sem conexão, as telas exibem "Não foi possível falar com o servidor da Can" e o botão "Tentar de novo", e o restante do aplicativo continua funcionando. Para demonstrar, basta desconectar a internet e abrir a loja. |
| Separação das responsabilidades de interface, validação e comunicação com a API | Interface em `lib/presentation/`, validação em `lib/domain/rules/` e comunicação com a API em `lib/data/` (`CanApiClient` e repositórios). |
| Aplicação empacotada para distribuição | Instalador gerado pelo Inno Setup, descrito na seção [Distribuição](#-distribuição). |

---

## 🚀 Instalação e execução local

### Pré-requisitos

- **Windows 10 ou 11**, em 64 bits.
- **Flutter:** versão 3.44 ou superior ([instalação para Windows](https://docs.flutter.dev/get-started/install/windows)).
- **Visual Studio 2022 ou superior:** com a carga de trabalho "Desenvolvimento para desktop com C++" e o componente "C++ ATL", utilizado pelo `flutter_secure_storage`.
- **Git:** opcional, caso queira clonar o repositório.
- **Conexão com a internet:** o aplicativo utiliza a Can Games API publicada em `https://api-can.arisesystem.com.br/api`.

### 1. Obter o projeto

```bash
git clone https://github.com/Wesley-Sousa-Dev/can-desktop.git
cd can-desktop
```

### 2. Instalar as dependências

```bash
flutter pub get
```

### 3. Executar o aplicativo

Com a API de produção:

```bash
flutter run -d windows
```

Com a API em execução na própria máquina, conforme o [README da API](https://github.com/Ana72Lu/can-api#readme):

```bash
flutter run -d windows --dart-define=CAN_API_URL=http://localhost:4000/api
```

Para instalar jogos com a API local, execute antes `npm run packages:download` no repositório da API, que baixa o pacote do jogo para a pasta `games-distros/`.

Para utilizar a lista de desejos, o carrinho e a biblioteca, cadastre uma conta pelo próprio aplicativo.

**Atenção:** como a API armazena os dados em memória, é necessário cadastrar uma nova conta sempre que o servidor da API for reiniciado.

### Comandos disponíveis

| Comando | Descrição |
|---|---|
| `flutter pub get` | Instala as dependências. |
| `flutter run -d windows` | Executa o aplicativo em modo de depuração. |
| `flutter analyze` | Verifica problemas no código. |
| `flutter test` | Executa os testes automatizados. |
| `dart format lib test` | Formata o código com 120 colunas. |
| `flutter build windows --release` | Gera o build de produção em `build/windows/x64/runner/Release/`. |

---

## 📦 Distribuição

O aplicativo é distribuído por um instalador gerado pelo [Inno Setup](https://jrsoftware.org/isinfo.php) 6.7 ou superior. O Inno Setup pode ser instalado pelo `winget`:

```bash
winget install --id JRSoftware.InnoSetup -e --scope user
```

### 1. Gerar o build de produção

```bash
flutter build windows --release
```

O build já aponta para a API de produção. As DLLs do Visual C++ (`msvcp140.dll`, `vcruntime140.dll` e as demais) são copiadas para a pasta `Release` pelo `windows/CMakeLists.txt`, então o aplicativo abre mesmo em um Windows sem o Visual C++ Redistributable instalado.

### 2. Gerar o instalador

```bash
"%LOCALAPPDATA%\Programs\Inno Setup 6\ISCC.exe" installer\can-setup.iss
```

O instalador é gerado em `build/installer/Can-Setup-<versão>.exe`, com a versão lida do `pubspec.yaml`. Ele:

- segue a identidade visual da Can, com o modo escuro, o fundo `#0F172A` e as imagens com o emblema, e exibe os textos em português;
- pergunta se a Can será instalada só para o usuário atual, sem exigir permissão de administrador, ou para todos os usuários do computador;
- cria o atalho no Menu Iniciar e, se o usuário escolher, na área de trabalho;
- oferece abrir a Can ao final da instalação;
- ao desinstalar, pergunta se os jogos baixados pela biblioteca também devem ser apagados.

As imagens do instalador estão em `installer/images/`. Caso o emblema ou as fontes mudem, gere-as novamente com `python installer/tools/generate_wizard_images.py`, que exige o Pillow.

### Alternativa sem instalador

A pasta `build/windows/x64/runner/Release/` também pode ser compactada e distribuída como `.zip`. Nesse caso, é necessário enviar a pasta inteira: o `can_desktop.exe` só abre com as DLLs e a pasta `data` ao lado dele.
