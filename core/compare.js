'use strict';
function calculate(site, {stalls, fee}) {
  const occupied = stalls * site.areaPerStall;
  if (!Number.isInteger(stalls) || stalls < 0 || occupied > site.area || !Number.isFinite(fee) || fee < 0)
    throw new RangeError('Invalid market plan');
  const income = stalls * fee, cost = site.fixedCost + site.costPerStall * stalls;
  return {stalls, occupied, open: site.area - occupied, income, cost, net: income - cost};
}
const el = id => document.getElementById(id);
const fmt = n => n.toLocaleString('en-US');
const usd = n => (n < 0 ? '−' : '') + '$' + fmt(Math.abs(n));
const base = calculate(scenario, scenario.base);
function redraw() {
  const plan = {stalls: el('stalls').valueAsNumber, fee: el('fee').valueAsNumber};
  const b = calculate(scenario, plan);
  el('n').value = plan.stalls;
  el('price').value = usd(plan.fee);
  const width = 400 * b.occupied / scenario.area;
  el('market').setAttribute('width', width);
  el('market').setAttribute('x', 400 - width);
  el('results').replaceChildren();
  for (const [title,key,format] of [
    ['摊位数','stalls',fmt],['市集占地','occupied',n=>fmt(n)+' ㎡'],['开放面积','open',n=>fmt(n)+' ㎡'],
    ['租金收入','income',usd],['运营支出','cost',usd],['当日结余','net',usd]]) {
    const row = el('results').insertRow();
    for (const value of [title,format(base[key]),format(b[key])]) row.insertCell().textContent = value;
  }
  const delta = (v,unit) => v === 0 ? '不变' : (v > 0 ? '增加 ' : '减少 ') + fmt(Math.abs(v)) + unit;
  el('impact').textContent = '与 A 相比，开放面积' + delta(b.open-base.open,' ㎡') +
    '，当日结余' + delta(b.net-base.net,' 美元') + '。';
}
function reset() {
  for (const [key,value] of Object.entries(scenario.alternative)) {
    const slider = el(key);
    [slider.min,slider.max,slider.step] = scenario.limits[key];
    slider.value = value;
    slider.oninput = redraw;
  }
  redraw();
}
el('formula').textContent = '可分配面积 ' + scenario.area + ' ㎡，每摊含通道 ' + scenario.areaPerStall +
  ' ㎡。收入为摊位数乘以日租金，运营支出为每日固定 ' + usd(scenario.fixedCost) + ' 加每摊 ' +
  usd(scenario.costPerStall) + '。当日结余为收入减支出。';
el('reset').onclick = reset;
reset();
