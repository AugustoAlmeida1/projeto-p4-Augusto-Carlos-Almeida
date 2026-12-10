# [P4-ETAPA-08] Comparação entre Funcional e Lógico

## Sistema de Gestão e Alocação de Rotas de Entrega

Esta comparação usa o código que está no repositório: `funcional/Alocacao.hs` (Haskell) e `logico/alocacao.pl` (Prolog). Os dois implementam o mesmo contrato da Etapa 02 (prioridade, depois distância, depois id; escolher o entregador de menor id que comporta o pedido) e passam pelos mesmos 15 casos de teste.

---

## 1. Representação

**Funcional.** Os dados são tipos declarados (`data Entregador`, `Pedido`, `Rota`, `Resultado`), com campos nomeados, como `pedPeso` e `entCapacidade`. Todos são imutáveis. A "carga" de uma rota não é guardada, e sim calculada: `cargaRota = sum . map pedPeso . rotaPedidos`. O problema é visto como uma cadeia de transformações: lista de pedidos, depois separar válidos, depois ordenar, depois distribuir.

**Lógico.** Os dados são termos sem tipo declarado: `entregador(1, 8, true)`, `pedido(2, 5, 3, 2)`, `rota(Entregador, Pedidos)`. Dados e regras usam a mesma notação, então o que seriam "dados de entrada" pode ser escrito como fatos (`base.pl`) e consultado. O problema é visto como um conjunto de relações: `pedido_valido/1`, `precede/2`, `pode_receber/2`, `escolhe/3`, `aloca/3`.

Um detalhe concreto: em Haskell, `pedPeso p` diz qual campo estou lendo. Em Prolog, `pedido(2,5,3,2)` é posicional, e preciso lembrar que o segundo argumento é o peso.

## 2. Controle

**Funcional.** O programador define transformações sobre dados e as compõe. No projeto, `alocar` é isto:

```haskell
(validos, invalidos) = partition pedidoValido pedidos
ordenados            = sortBy compararPedidos validos
(rotasFinais, pendentes) = distribuir rotasIniciais [] ordenados
```

Cada linha produz um valor novo a partir do anterior. Quem controla o processo sou eu, pela forma como encadeei as funções, e a ordem de avaliação vem das dependências entre os dados.

**Lógico.** O programador define relações e consultas, e quem controla a execução é o motor de inferência: ele tenta as cláusulas de cima para baixo, os objetivos da esquerda para a direita, e volta atrás (backtracking) quando algo falha. No projeto, `aloca/3` declara a relação entre a entrada e o resultado:

```prolog
aloca(Es, Ps, resultado(Rotas, Pend, Inv)) :-
    separa(Ps, Validos, Inv),
    ordena(Validos, Ordenados),
    rotas_iniciais(Es, Iniciais),
    distribui(Iniciais, Ordenados, Rotas, Pend).
```

Na teoria a ordem dos objetivos não deveria importar, mas na prática importa: `ordena(Validos, ...)` precisa vir depois de `separa`, porque `Validos` só tem valor depois dela. O controle do Prolog é implícito, mas não é invisível.

## 3. Busca

**Funcional.** A busca é uma função que eu escrevi. `escolherRota` filtra todas as rotas que comportam o pedido e depois pega a de menor id; se não houver nenhuma, devolve `Nothing`:

```haskell
case filter (podeReceber p) rotas of
  []         -> Nothing
  candidatas -> Just (minimumBy (comparing (entId . rotaEntregador)) candidatas)
```

**Lógico.** A busca é um mecanismo da linguagem. `escolhe/3` usa `member/2`, que o backtracking percorre, e diz apenas que a rota escolhida comporta o pedido e que **não existe** outra rota que também comporte com id menor (negação por falha). O corte (`!`) confirma a primeira solução. Eu não escrevi nenhum laço de procura. As consultas à base (por exemplo, `entregador(Id, Cap, true), Cap >= 8`) também são busca: cada `;` pede a próxima resposta.

## 4. Recursão

**Funcional.** A recursão explícita aparece em um ponto principal, `distribuir`, que é recursiva de cauda com um acumulador de pendentes. O resto da repetição é escondido por funções de alta ordem: `map`, `filter`, `sum`, `partition`, `sortBy`. Por exemplo, a soma das cargas é `sum . map pedPeso`, sem recursão escrita.

**Lógico.** A recursão é o único jeito de repetir. Em Prolog quase tudo no núcleo é recursivo: `soma_pesos`, `separa`, `ordena`/`insere`, `rotas_iniciais`, `substitui` e `distribui`. A mesma soma que em Haskell é uma linha vira uma relação com caso base e caso recursivo (`soma_pesos([], 0).` e `soma_pesos([P|Ps], T) :- ...`). Por isso o código lógico ficou com mais recursão visível.

## 5. Determinismo

**Funcional.** Todas as funções são determinísticas: a mesma entrada sempre devolve a mesma saída, e cada chamada devolve um único valor. A possibilidade de "não haver resposta" é modelada com `Maybe`, e não com várias soluções.

**Lógico.** Aqui a diferença é mais sutil. Por natureza, uma relação pode ter várias soluções, e isso aparece nas consultas à base: `pedido(Id, Peso, 3, _)` devolve dois pedidos, um por vez. Já o cálculo de alocação (`aloca/3`) **precisa** ser determinístico, porque o contrato manda uma única resposta. Para isso tive de forçar o determinismo: as cláusulas de `distribui/4` são mutuamente exclusivas por causa de `\+ escolhe(...)`, e usei corte em `escolhe/3` e `substitui/3`. Sem esses cuidados, o backtracking poderia devolver soluções repetidas ou erradas.

Resumindo: no funcional, o determinismo é a regra; no lógico, é algo que precisei construir sobre uma linguagem que por padrão admite várias soluções.

## 6. Legibilidade

Cada um expressou melhor alguns pontos.

- **Regra de ordenação.** Em Prolog, as três cláusulas de `precede/2` se leem quase como o texto do contrato (prioridade maior, depois menor distância, depois menor id). Em Haskell, `comparing (Down . pedPrioridade) <> comparing pedDistancia <> comparing pedId` também é curto, mas exige conhecer `Down` e `<>`.
- **"Escolher o de menor id que comporta".** Em Prolog, `escolhe/3` descreve a regra do contrato ("não existe outra com id menor"), mas o `\+ ( member(...), ..., IdO < IdR )` aninhado é difícil de ler. Em Haskell, `filter` e `minimumBy` são mais diretos.
- **Fluxo geral.** O `alocar` em Haskell se lê como um pipeline de cima para baixo. Em Prolog, `aloca/3` tem estrutura parecida, mas os argumentos extras (`Validos`, `Ordenados`, `Iniciais`) deixam o fluxo menos óbvio.
- **Dados.** Os campos nomeados do Haskell são mais legíveis que os argumentos posicionais do Prolog.

## 7. Manutenção

- **Mudar o critério de desempate.** Em Haskell, acrescento mais um `comparing ... <>` à composição. Em Prolog, acrescento ou altero uma cláusula de `precede/2`, mas preciso garantir que as cláusulas continuem mutuamente exclusivas, senão aparecem soluções duplicadas.
- **Mudar a estrutura dos dados** (por exemplo, acrescentar um campo ao pedido). Em Haskell, o compilador aponta os usos que deixaram de bater com o novo tipo. Em Prolog, nada avisa: como `pedido(...)` é só um termo, um pedido montado com a quantidade errada de argumentos (por exemplo, sem a distância) simplesmente não casa com as regras, e a consulta vira `false` sem mensagem. Esse foi o ponto mais frágil do Prolog.
- **Acrescentar pedidos ou entregadores.** Em Prolog basta adicionar fatos em `base.pl`, sem mexer em regra. Em Haskell, os dados vão como argumentos nos testes ou numa lista.
- **Trocar a estratégia de escolha do entregador.** Nos dois casos reescrevo uma única definição (`escolherRota` ou `escolhe/3`). Em Haskell, passar a função como parâmetro de `distribuir` deixaria a troca ainda mais fácil.

Em manutenção, achei o funcional mais seguro, por causa do compilador; o lógico é mais flexível para os dados.

## 8. Expressividade

**Onde o funcional foi mais expressivo.**
- Transformar dados em cadeia: `partition`, `sortBy` e `distribuir` formam um pipeline claro.
- Compor pequenas funções: `cargaRota` e `compararPedidos` são composições de funções menores.
- Imutabilidade: `alocar` não altera nada, então chamá-la duas vezes com a mesma entrada dá o mesmo resultado, e não existe "reiniciar o estado".

**Onde o lógico foi mais expressivo.**
- Perguntar de vários jeitos com a mesma definição: `pedido(Id, Peso, 3, _)` pergunta "quais pedidos têm prioridade 3?", e `pedido(4, P, Pr, D)` pergunta "quais são os dados do pedido 4?". Em Haskell, cada uma dessas perguntas pediria uma função diferente.
- Unificação como filtro: `pode_receber(rota(entregador(_, Cap, true), ...), ...)` só casa com entregadores disponíveis, sem um `if`.
- Regras como especificação: `precede/2` e `escolhe/3` descrevem o que é verdade, e não os passos.
- Os testes como fatos, comparados por unificação (`testes.pl`).

## 9. Conclusão

Nenhum dos dois é "melhor" de forma geral. O que muda é o tipo de problema.

- O **funcional** foi mais adequado para este projeto. O problema, como definido no contrato, é uma regra gulosa e determinística, que é essencialmente uma cadeia de transformações. Em Haskell isso saiu curto, com tipos que o compilador confere e sem estado a gerenciar. A desvantagem é que quem não conhece a sintaxe e a composição de funções demora a ler.
- O **lógico** foi mais adequado para expressar as regras e para consultar a base de conhecimento de várias formas. A desvantagem apareceu justamente porque o problema é determinístico: tive de usar negação por falha e corte para impedir múltiplas soluções, e a falta de tipos faz erros virarem `false` silencioso. O núcleo de `distribui/4` acabou sequencial, parecido com o funcional.
- Se o problema fosse outro, por exemplo achar **a melhor distribuição possível** entre todos os pedidos e entregadores (otimização, com várias soluções candidatas), a balança mudaria: o lógico, com sua busca e seu backtracking embutidos, ficaria mais natural, e o funcional exigiria escrever essa busca à mão. Esse caso está fora do escopo definido na Etapa 01.

| Aspecto | Funcional (Haskell) | Lógico (Prolog) |
|---|---|---|
| Representação | tipos e campos nomeados, imutáveis | termos posicionais, sem tipo |
| Controle | eu componho as transformações | o motor de inferência decide a execução |
| Busca | função escrita por mim (`filter` + `minimumBy`) | embutida (`member` + backtracking) |
| Recursão | uma explícita (`distribuir`); o resto em `map`/`filter` | em quase tudo |
| Determinismo | por padrão | precisou de `\+` e corte |
| Manutenção | o compilador avisa os erros | erros viram `false` silencioso |
| Mais expressivo em | pipelines e composição | consultas e regras declarativas |
