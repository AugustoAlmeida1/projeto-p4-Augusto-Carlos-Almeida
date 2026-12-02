% ============================================================
% Alocacao de entregas - paradigma LOGICO (Etapa 07, SWI-Prolog)
%
% Aqui nao existe "passo a passo": o programa DECLARA relacoes.
% A pergunta deixa de ser "que passos executar?" e passa a ser
% "que relacoes precisam ser verdadeiras para a consulta valer?".
%
% Termos usados (dados, nao objetos):
%   entregador(Id, Capacidade, Disponivel)   Disponivel = true | false
%   pedido(Id, Peso, Prioridade, Distancia)
%   rota(Entregador, ListaDePedidos)
%   resultado(Rotas, Pendentes, Invalidos)
% ============================================================

% ------------------------------------------------------------
% Validacao: um pedido e valido se peso > 0 e prioridade em 1..3
% ------------------------------------------------------------
pedido_valido(pedido(_, Peso, Prio, _)) :-
    Peso > 0,
    member(Prio, [1, 2, 3]).

% separa(Pedidos, Validos, Invalidos): relacao entre uma lista e
% suas duas partes. Usa NEGACAO POR FALHA (\+) para o 2o caso.
separa([], [], []).
separa([P|Ps], [P|Vs], Is) :-
    pedido_valido(P),
    separa(Ps, Vs, Is).
separa([P|Ps], Vs, [P|Is]) :-
    \+ pedido_valido(P),
    separa(Ps, Vs, Is).

% ------------------------------------------------------------
% Ordem do contrato (Etapa 02), expressa como RELACAO:
% precede(A, B) vale quando A deve ser atendido antes de B.
%   1) prioridade maior primeiro;
%   2) mesma prioridade (a variavel P repetida forca a igualdade
%      por UNIFICACAO): menor distancia primeiro;
%   3) mesma prioridade e distancia: menor id primeiro.
% ------------------------------------------------------------
precede(pedido(_, _, P1, _), pedido(_, _, P2, _)) :-
    P1 > P2.
precede(pedido(_, _, P, D1), pedido(_, _, P, D2)) :-
    D1 < D2.
precede(pedido(I1, _, P, D1), pedido(I2, _, P, D2)) :-
    D1 =:= D2,
    I1 < I2.

% ordena(Lista, Ordenada): Ordenada e a lista obtida inserindo cada
% elemento na posicao certa segundo precede/2 (RECURSAO).
ordena([], []).
ordena([X|Xs], Ordenada) :-
    ordena(Xs, Parcial),
    insere(X, Parcial, Ordenada).

insere(X, [], [X]).
insere(X, [Y|Ys], [X, Y|Ys]) :-
    precede(X, Y).
insere(X, [Y|Ys], [Y|Zs]) :-
    \+ precede(X, Y),
    insere(X, Ys, Zs).

% ------------------------------------------------------------
% Capacidade
% ------------------------------------------------------------
soma_pesos([], 0).
soma_pesos([pedido(_, Peso, _, _)|Ps], Total) :-
    soma_pesos(Ps, Resto),
    Total is Peso + Resto.

% So casa com rotas cujo entregador esta disponivel: o "true" no
% padrao do argumento e verificado por UNIFICACAO.
pode_receber(rota(entregador(_, Cap, true), Pedidos), pedido(_, Peso, _, _)) :-
    soma_pesos(Pedidos, Carga),
    Carga + Peso =< Cap.

id_rota(rota(entregador(Id, _, _), _), Id).

% ------------------------------------------------------------
% escolhe(Rotas, Pedido, Rota): Rota e uma das Rotas (member/2
% faz a BUSCA por BACKTRACKING) que pode receber o pedido e tal
% que NAO existe outra rota que tambem possa receber com id menor.
% O corte (!) confirma a primeira solucao encontrada.
% ------------------------------------------------------------
escolhe(Rotas, Pedido, Rota) :-
    member(Rota, Rotas),
    pode_receber(Rota, Pedido),
    id_rota(Rota, IdR),
    \+ ( member(Outra, Rotas),
         pode_receber(Outra, Pedido),
         id_rota(Outra, IdO),
         IdO < IdR ),
    !.

atribui(Pedido, rota(E, Ps), rota(E, Ps2)) :-
    append(Ps, [Pedido], Ps2).

% substitui(Nova, Rotas, NovasRotas): troca a rota do mesmo entregador.
substitui(_, [], []).
substitui(Nova, [Velha|Rs], [Nova|Rs]) :-
    id_rota(Nova, Id),
    id_rota(Velha, Id),
    !.
substitui(Nova, [R|Rs], [R|Novas]) :-
    substitui(Nova, Rs, Novas).

% Uma rota inicial (vazia) para cada entregador DISPONIVEL.
rotas_iniciais([], []).
rotas_iniciais([entregador(Id, Cap, true)|Es], [rota(entregador(Id, Cap, true), [])|Rs]) :-
    rotas_iniciais(Es, Rs).
rotas_iniciais([entregador(_, _, false)|Es], Rs) :-
    rotas_iniciais(Es, Rs).

% distribui(RotasAtuais, PedidosOrdenados, RotasFinais, Pendentes)
distribui(Rotas, [], Rotas, []).
distribui(Rotas, [P|Ps], Finais, Pendentes) :-
    escolhe(Rotas, P, R),
    atribui(P, R, R2),
    substitui(R2, Rotas, Novas),
    distribui(Novas, Ps, Finais, Pendentes).
distribui(Rotas, [P|Ps], Finais, [P|Pendentes]) :-
    \+ escolhe(Rotas, P, _),
    distribui(Rotas, Ps, Finais, Pendentes).

% ------------------------------------------------------------
% Relacao principal: o resultado e consequencia logica das
% relacoes acima.
% ------------------------------------------------------------
aloca(Entregadores, Pedidos, resultado(Rotas, Pendentes, Invalidos)) :-
    separa(Pedidos, Validos, Invalidos),
    ordena(Validos, Ordenados),
    rotas_iniciais(Entregadores, Iniciais),
    distribui(Iniciais, Ordenados, Rotas, Pendentes).
