% Base de conhecimento de demonstracao (usada nas consultas).
% Carregue com:  swipl base.pl
:- [alocacao].

% entregador(Id, Capacidade, Disponivel)
entregador(1, 8, true).
entregador(2, 8, true).
entregador(3, 12, false).

% pedido(Id, Peso, Prioridade, Distancia)
pedido(1, 5, 3, 5).
pedido(2, 5, 3, 2).
pedido(3, 3, 1, 1).
pedido(4, 6, 5, 1).      % invalido: prioridade fora de 1..3

% Reune os fatos da base e aciona a relacao aloca/3.
aloca_base(Resultado) :-
    findall(entregador(I, C, D), entregador(I, C, D), Entregadores),
    findall(pedido(I, W, P, D), pedido(I, W, P, D), Pedidos),
    aloca(Entregadores, Pedidos, Resultado).
