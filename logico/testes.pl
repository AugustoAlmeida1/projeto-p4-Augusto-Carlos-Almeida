% Casos de teste da Etapa 02 (TC01-TC15) sobre a implementacao logica.
%
% Os testes sao FATOS: teste(Nome, Descricao, Entregadores, Pedidos,
%                            RotasEsperadas, PendentesEsperados, InvalidosEsperados)
% onde cada rota esperada e r(IdEntregador, IdsDosPedidos, Carga).
% A comparacao e feita por UNIFICACAO (valor calculado = valor esperado).
%
% Executar:  swipl -q -g main -t halt testes.pl

:- [alocacao].

teste('TC01', 'alocacao simples, um pedido cabe em um entregador',
      [entregador(1,10,true)], [pedido(1,5,2,3)],
      [r(1,[1],5)], [], []).
teste('TC02', 'prioridade mais alta atendida primeiro, mesmo mais distante',
      [entregador(1,20,true)], [pedido(1,5,1,5), pedido(2,5,3,10)],
      [r(1,[2,1],10)], [], []).
teste('TC03', 'mesma prioridade: desempate pela menor distancia',
      [entregador(1,20,true)], [pedido(1,4,2,8), pedido(2,4,2,3)],
      [r(1,[2,1],8)], [], []).
teste('TC04', 'pedido excede a capacidade do unico entregador',
      [entregador(1,5,true)], [pedido(1,8,2,1)],
      [r(1,[],0)], [1], []).
teste('TC05', 'pedido que nao cabe mais no primeiro entregador vai para o proximo disponivel',
      [entregador(1,10,true), entregador(2,10,true)], [pedido(1,6,2,1), pedido(2,6,2,1)],
      [r(1,[1],6), r(2,[2],6)], [], []).
teste('TC06', 'entregador indisponivel e ignorado na alocacao',
      [entregador(1,10,false), entregador(2,10,true)], [pedido(1,5,2,1)],
      [r(2,[1],5)], [], []).
teste('TC07', 'prioridade alta consome a capacidade, deixando a baixa pendente',
      [entregador(1,10,true)], [pedido(1,7,3,2), pedido(2,5,1,1)],
      [r(1,[1],7)], [2], []).
teste('TC08', 'combinacao de prioridade, desempate por distancia e distribuicao entre dois entregadores',
      [entregador(1,8,true), entregador(2,8,true)],
      [pedido(1,5,3,5), pedido(2,5,3,2), pedido(3,3,1,1)],
      [r(1,[2,3],8), r(2,[1],5)], [], []).
teste('TC09', 'pedido de maior prioridade fica pendente por exceder capacidade de todos',
      [entregador(1,5,true), entregador(2,5,true)], [pedido(1,6,3,1), pedido(2,4,2,1)],
      [r(1,[2],4), r(2,[],0)], [1], []).
teste('TC10', 'dois pedidos preenchem exatamente dois entregadores diferentes',
      [entregador(1,5,true), entregador(2,5,true)], [pedido(1,5,2,1), pedido(2,5,2,2)],
      [r(1,[1],5), r(2,[2],5)], [], []).
teste('TC11', 'capacidade exata: soma dos pesos alocados igual a capacidade maxima',
      [entregador(1,10,true)], [pedido(1,6,2,1), pedido(2,4,2,2)],
      [r(1,[1,2],10)], [], []).
teste('TC12', 'empate total (mesma prioridade e distancia): desempate pelo menor id',
      [entregador(1,20,true)], [pedido(1,3,2,5), pedido(2,3,2,5)],
      [r(1,[1,2],6)], [], []).
teste('TC13', 'entrada totalmente vazia',
      [], [],
      [], [], []).
teste('TC14', 'prioridade invalida (fora de 1..3): pedido rejeitado, nao processado',
      [entregador(1,10,true)], [pedido(1,5,5,1)],
      [r(1,[],0)], [], [1]).
teste('TC15', 'peso invalido (nao positivo): pedido rejeitado, nao processado',
      [entregador(1,10,true)], [pedido(1,-2,2,1)],
      [r(1,[],0)], [], [1]).

% ---- Relacoes auxiliares (puras) ----
ids_pedidos([], []).
ids_pedidos([pedido(Id, _, _, _)|Ps], [Id|Ids]) :-
    ids_pedidos(Ps, Ids).

resumo_rota(rota(entregador(Id, _, _), Ps), r(Id, Ids, Carga)) :-
    ids_pedidos(Ps, Ids),
    soma_pesos(Ps, Carga).

% Um teste passa se o resultado calculado UNIFICA com o esperado.
passou(Nome) :-
    teste(Nome, _, Es, Ps, EsperadoRotas, EsperadoPend, EsperadoInv),
    aloca(Es, Ps, resultado(Rotas, Pend, Inv)),
    maplist(resumo_rota, Rotas, EsperadoRotas),
    ids_pedidos(Pend, EsperadoPend),
    ids_pedidos(Inv, EsperadoInv).

% ---- Unico ponto com entrada/saida ----
relatar(Nome) :-
    teste(Nome, Descricao, _, _, _, _, _),
    (   passou(Nome)
    ->  Status = 'OK '
    ;   Status = 'FAI'
    ),
    format("[~w] ~w - ~w~n", [Status, Nome, Descricao]).

main :-
    findall(Nome, teste(Nome, _, _, _, _, _, _), Nomes),
    forall(member(Nome, Nomes), relatar(Nome)),
    findall(N, (member(N, Nomes), passou(N)), Passaram),
    length(Nomes, Total),
    length(Passaram, Ok),
    format("~n~w/~w casos de teste passaram.~n", [Ok, Total]),
    Ok =:= Total.
