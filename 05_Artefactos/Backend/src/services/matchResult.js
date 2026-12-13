/**
 * Regras do resultado de uma partida (combinadas pelo grupo):
 *
 *  - Cada jogador que aceitou vota: um vencedor OU empate.
 *  - Votos diferentes            => DISPUTED (podem voltar a votar).
 *  - 1x1                         => confirma quando os DOIS votam o mesmo.
 *  - Multiplayer (ex.: Commander) => confirma quando MAIS DE METADE votou o mesmo
 *                                   e ninguém votou diferente (maioria sem conflito).
 *  - Prazo de 24 h (report_deadline_at) passado sem confirmação => UNCONFIRMED
 *    (a partida não conta para as estatísticas).
 */

/**
 * @param {Array<{user_id:number, reported_at:any, reported_draw:any, reported_winner_id:any}>} accepted
 *        participantes que aceitaram a partida (com os votos)
 * @param {{ isOneVsOne: boolean, deadlinePassed?: boolean }} options
 * @returns {{ outcome: 'CONFIRMED'|'DISPUTED'|'WAITING'|'UNCONFIRMED',
 *             winnerId: number|null, isDraw: boolean, votes: number, needed: number }}
 */
function evaluateVotes(accepted, { isOneVsOne, deadlinePassed = false }) {
  const total = accepted.length;
  const votes = accepted.filter((p) => p.reported_at !== null && p.reported_at !== undefined);
  const keyOf = (p) => (Number(p.reported_draw) === 1 || p.reported_draw === true
    ? 'DRAW'
    : `W:${Number(p.reported_winner_id)}`);
  const keys = new Set(votes.map(keyOf));

  // 1x1: os dois; multiplayer: mais de metade (ex.: 4 jogadores => 3; 3 => 2)
  const needed = isOneVsOne ? total : Math.floor(total / 2) + 1;
  const base = { winnerId: null, isDraw: false, votes: votes.length, needed };

  if (keys.size > 1) {
    return { ...base, outcome: deadlinePassed ? 'UNCONFIRMED' : 'DISPUTED' };
  }

  if (keys.size === 1 && votes.length >= needed && total >= 2) {
    const key = [...keys][0];
    const isDraw = key === 'DRAW';
    return {
      ...base,
      outcome: 'CONFIRMED',
      isDraw,
      winnerId: isDraw ? null : Number(key.slice(2)),
    };
  }

  return { ...base, outcome: deadlinePassed ? 'UNCONFIRMED' : 'WAITING' };
}

module.exports = { evaluateVotes };
