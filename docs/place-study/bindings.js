'use strict'

// A design review catalog, independent of the renderer. A missing slot is
// unknown, an explicitly excluded one is out of frame. Neither spawns a prop.
const placeStudy = (() => {
  const places = [
    {
      city: 'nyc', site: 'bryant-park', zone: 'north', period: 'modern-summer',
      garden: {
        seat: {form: 'bistro', actions: ['sit', 'move'], posture: 'upright'},
        plants: {form: 'plane-allee', actions: ['shade']}
      },
      street: {
        segment: 'w42', traffic: 'right',
        taxi: {form: 'yellow-cab', actions: ['hail']},
        bus: {form: 'single-deck', route: 'M42', actions: []}
      }
    },
    {
      city: 'nyc', site: 'high-line', zone: 'rail-yards-walk', period: 'modern-summer',
      garden: {
        seat: {form: 'peel-up', actions: ['sit'], posture: 'along-bench'},
        plants: {form: 'rail-border', actions: []}
      },
      // This section is on the viaduct. Never copy W 42 St onto the path.
      street: {segment: 'upper-path', excluded: ['taxi', 'bus']}
    },
    {
      city: 'london', site: 'green-park', zone: 'lawn', period: 'modern-summer',
      garden: {
        seat: {form: 'deckchair', actions: ['hire', 'sit'], requires: 'hire', posture: 'recline'},
        plants: {form: 'plane-pasture', actions: ['shade']}
      },
      // A city-level comparison only. No service has been assigned to a stop.
      street: {
        segment: 'city-study', traffic: 'left',
        taxi: {form: 'black-cab', actions: ['hail']},
        bus: {form: 'double-deck', actions: []}
      }
    }
  ]

  function resolve(context, slot) {
    const place = places.find(p => ['city', 'site', 'zone', 'period'].every(k => p[k] === context?.[k]))
    if (!place) return {status: 'unknown'}
    const road = slot === 'taxi' || slot === 'bus'
    if (road && context.segment !== place.street.segment) return {status: 'unknown'}
    if (road && place.street.excluded?.includes(slot)) return {status: 'excluded'}
    const asset = road ? place.street[slot] : ['seat', 'plants'].includes(slot) && place.garden[slot]
    if (!asset || (slot === 'bus' && context.route != null && context.route !== asset.route))
      return {status: 'unknown'}
    return {...asset, actions: [...asset.actions], status: 'study'}
  }

  // In this study "hire" records permission only. No prices or money move.
  function permitted(asset, action, state = {}) {
    if (asset.status !== 'study' || !asset.actions.includes(action)) return false
    if (action === 'hail') return state.available === true
    if (action === 'shade') return state.inShadow === true
    if (state.occupied) return false
    if (action === 'hire') return !state.hired
    return asset.requires !== 'hire' || state.hired === true
  }
  return {places, resolve, permitted}
})()

if (typeof module !== 'undefined') module.exports = placeStudy
