import { LEVEL_LABELS, parseLevel } from "@/utils/constants";
import type { PortfolioSkill } from "@/types";

interface DiscoveredSkillProps {
  skill: PortfolioSkill;
}

// Only high confidence counts as confirmed; the others say what they are.
function confidenceLabel(confidence: string | undefined): string {
  const value = confidence?.toLowerCase();
  return value === "high" ? "confirmed" : `${value ?? "unknown"} confidence`;
}

export default function DiscoveredSkill({ skill }: DiscoveredSkillProps) {
  return (
    <div className="text-sm flex items-center gap-2">
      <span className="font-medium">{skill.skill_label}</span>
      <span className="text-muted-foreground">
        {LEVEL_LABELS[parseLevel(skill.ai_level)]} ({confidenceLabel(skill.ai_confidence)})
      </span>
      <span className="text-xs text-muted-foreground">— Not required for this role, may be additive.</span>
    </div>
  );
}
