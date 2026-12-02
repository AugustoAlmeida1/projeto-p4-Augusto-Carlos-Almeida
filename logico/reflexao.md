# [P4-ETAPA-07] Reflexão — Implementação Lógica (Prolog)

## 1. Mudança de modelo

Nas etapas anteriores eu escrevia **como** chegar ao resultado: laços e
atribuição em C, objetos que se alteram em Java, transformações de listas
em Haskell. Em Prolog a pergunta passou a ser **"quais relações precisam ser
verdadeiras para que esta consulta seja satisfeita?"**.

- Em vez de uma função `ordenarPedidos` com um comparador, existe a relação
  `precede(A, B)`: "A deve ser atendido antes de B". As três regras do
  contrato (prioridade, distância, id) viraram três cláusulas.
- Em vez de `indiceEntregadorDisponivel` percorrendo um vetor, existe
  `escolhe(Rotas, Pedido, Rota)`: "Rota é uma das rotas, comporta o pedido, e
  não existe outra que comporte com id menor". Não escrevi nenhuma busca:
  quem procura é o motor de inferência.
- Em vez de devolver `-1`, lançar exceção ou devolver `Maybe`, o caso "ninguém
  comporta" é simplesmente **a consulta falhar**, e o `\+` trata isso.

## 2. Conceitos usados no código

| Conceito | Onde aparece |
|---|---|
| Fatos | `entregador/3` e `pedido/4` em `base.pl`; os casos `teste/7` |
| Regras | `pedido_valido/1`, `precede/2`, `pode_receber/2`, `escolhe/3`, `aloca/3` |
| Relações | `separa/3`, `ordena/2`, `substitui/3`: descrevem a ligação entre uma lista e o resultado (lista e suas partes) |
| Variáveis lógicas | consultas como `pedido(Id, Peso, 3, _)`: a variável é preenchida pela busca |
| Unificação | `entregador(_, Cap, true)` filtra disponíveis; `P` repetido em `precede/2` força prioridades iguais; os testes comparam resultado e esperado por unificação |
| Recursão | `ordena/2`, `soma_pesos/2`, `distribui/4`, `separa/3` |
| Busca e backtracking | `member/2` em `escolhe/3`; consultas 4 e 5 devolvem várias respostas com `;` |
| Corte (`!`) | `escolhe/3` (confirma a primeira solução) e `substitui/3` (evita que a cláusula geral também case com a rota já trocada) |
| Negação por falha (`\+`) | `separa/3`, `insere/3`, `distribui/4`, `escolhe/3` |

## 3. Onde o motor de inferência participa

A busca do entregador (`member` + `\+`), a verificação de disponibilidade e a
comparação dos testes são feitas pela **unificação e pelo backtracking** da
linguagem, não por laços escritos por mim.

## 4. Limites (honestidade)

- O problema, pelo contrato da Etapa 02, é uma regra **gulosa e
  determinística**: os pedidos são atendidos em ordem fixa, um de cada vez.
  Por isso `distribui/4` ainda tem uma estrutura sequencial (recursão sobre a
  lista ordenada), parecida com a versão funcional. O ganho do Prolog aqui é
  declarativo (regras como `precede/2` e `escolhe/3` descrevem o que vale), não
  de busca livre.
- Um problema de alocação **ótima** (por exemplo, a melhor distribuição
  possível entre todos os pedidos) aproveitaria muito mais o backtracking,
  mas isso está fora do escopo definido na Etapa 01.
- Usei `append/3` e `findall/3` da biblioteca padrão, e o corte em dois
  pontos. Considero ambos cortes seguros, porque só confirmam a única solução
  possível, mas quem usa corte precisa justificar, e deixei isso comentado no código.
