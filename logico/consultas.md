# [P4-ETAPA-07] Consultas — Implementação Lógica (Prolog)

Como rodar as consultas (base de demonstração em `base.pl`):

```
cd logico
swipl base.pl
?- <consulta>.
```

Quando houver mais de uma resposta, digite `;` para pedir a próxima (isso é
o **backtracking**). Se o SWI-Prolog ficar esperando depois de uma resposta
única, aperte Enter. Para sair: `halt.`

Base de conhecimento (`base.pl`):

```
entregador(1, 8, true).   entregador(2, 8, true).   entregador(3, 12, false).
pedido(1, 5, 3, 5).  pedido(2, 5, 3, 2).  pedido(3, 3, 1, 1).  pedido(4, 6, 5, 1).
```

---

### Consulta 1
`?- pedido_valido(pedido(1,5,3,5)).`
**Resultado esperado:** `true.`
**Explicação:** os argumentos unificam com a cabeça da regra, `5 > 0` é verdadeiro e `3` é membro de `[1,2,3]`.

### Consulta 2
`?- pedido_valido(pedido(4,6,5,1)).`
**Resultado esperado:** `false.`
**Explicação:** `5` não é membro de `[1,2,3]`, então o corpo da regra falha e o pedido não é válido.

### Consulta 3
`?- pedido(4, P, Pr, D), \+ pedido_valido(pedido(4, P, Pr, D)).`
**Resultado esperado:** `P = 6, Pr = 5, D = 1.`
**Explicação:** primeiro o fato do pedido 4 instancia as variáveis lógicas; depois a **negação por falha** (`\+`) é verdadeira porque `pedido_valido/1` falha para esse pedido.

### Consulta 4
`?- pedido(Id, Peso, 3, _).`
**Resultado esperado:** `Id = 1, Peso = 5 ;` e depois `Id = 2, Peso = 5.`
**Explicação:** busca na base por todos os pedidos de prioridade 3. O Prolog devolve uma solução e, ao receber `;`, volta atrás (**backtracking**) para achar a próxima.

### Consulta 5
`?- entregador(Id, Cap, true), Cap >= 8.`
**Resultado esperado:** `Id = 1, Cap = 8 ;` e depois `Id = 2, Cap = 8.`
**Explicação:** o `true` no terceiro argumento filtra por unificação só os disponíveis (o entregador 3 não entra); `Cap >= 8` filtra pela capacidade.

### Consulta 6
`?- precede(pedido(2,5,3,2), pedido(1,5,3,5)).`
**Resultado esperado:** `true.`
**Explicação:** mesma prioridade (3 = 3, a variável repetida `P` exige a igualdade por unificação), e a distância 2 é menor que 5, então o pedido 2 precede o 1.

### Consulta 7
`?- precede(pedido(3,3,1,1), pedido(1,5,3,5)).`
**Resultado esperado:** `false.`
**Explicação:** a prioridade 1 não é maior que 3, e as prioridades diferentes impedem as outras duas cláusulas de `precede/2` de unificar.

### Consulta 8
`?- ordena([pedido(3,3,1,1), pedido(1,5,3,5), pedido(2,5,3,2)], O).`
**Resultado esperado:** `O = [pedido(2,5,3,2), pedido(1,5,3,5), pedido(3,3,1,1)].`
**Explicação:** `ordena/2` é recursiva: ordena a cauda e insere a cabeça com `insere/3`, que usa `precede/2` para achar a posição. Resultado: prioridade 3 antes da 1, e entre as de prioridade 3, a mais próxima primeiro.

### Consulta 9
`?- separa([pedido(1,5,3,5), pedido(4,6,5,1)], V, I).`
**Resultado esperado:** `V = [pedido(1,5,3,5)], I = [pedido(4,6,5,1)].`
**Explicação:** `separa/3` relaciona uma lista com suas partes válida e inválida. A segunda cláusula usa `pedido_valido/1`, e a terceira usa `\+ pedido_valido/1`.

### Consulta 10
`?- pode_receber(rota(entregador(1,8,true), [pedido(2,5,3,2)]), pedido(3,3,1,1)).`
**Resultado esperado:** `true.`
**Explicação:** a carga atual é 5 e `5 + 3 =< 8`, e o entregador está disponível (unifica com `true`).

### Consulta 11
`?- pode_receber(rota(entregador(1,8,true), [pedido(2,5,3,2)]), pedido(1,5,3,5)).`
**Resultado esperado:** `false.`
**Explicação:** `5 + 5 = 10`, que excede a capacidade 8, então a relação não se satisfaz.

### Consulta 12
`?- escolhe([rota(entregador(1,8,true),[pedido(2,5,3,2)]), rota(entregador(2,8,true),[])], pedido(3,3,1,1), R).`
**Resultado esperado:** `R = rota(entregador(1,8,true), [pedido(2,5,3,2)]).`
**Explicação:** `member/2` tenta as rotas por backtracking. As duas comportam o pedido, mas a regra exige que **não exista** outra rota que também comporte com id menor (negação por falha). Vale a de id 1, e o corte (`!`) confirma essa solução.

### Consulta 13
`?- aloca_base(resultado(Rotas, Pend, Inv)).`
**Resultado esperado:**
```
Rotas = [rota(entregador(1,8,true), [pedido(2,5,3,2), pedido(3,3,1,1)]),
         rota(entregador(2,8,true), [pedido(1,5,3,5)])],
Pend = [],
Inv = [pedido(4,6,5,1)].
```
**Explicação:** coleta os fatos da base e deixa o motor de inferência resolver as relações em cadeia (`separa`, `ordena`, `rotas_iniciais`, `distribui`). O entregador 3 não aparece por estar indisponível, e o pedido 4 vai para os inválidos. É o caso TC08 do contrato da Etapa 02.
