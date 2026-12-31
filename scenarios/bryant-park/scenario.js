// Synthetic inputs only. Area in m², money in USD per market day.
const scenario = {
  id: 'bryant-park', area: 2000, areaPerStall: 20, fixedCost: 1200, costPerStall: 25,
  base: {stalls: 20, fee: 100}, alternative: {stalls: 35, fee: 100},
  limits: {stalls: [5, 60, 1], fee: [40, 200, 5]}
};
