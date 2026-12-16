import { ACTION_RULES } from '../data/actionTuning';


export function lanternLightRadius(energy: number, raised = false) {
  const ratio = Math.min(1, Math.max(0, energy / ACTION_RULES.maxLanternEnergy));
  const radius = ACTION_RULES.lanternEmptyRadius
    + (ACTION_RULES.lanternFullRadius - ACTION_RULES.lanternEmptyRadius) * ratio;
  return raised && ratio > 0 ? radius * ACTION_RULES.lanternRaisedRadiusMultiplier : radius;
}
