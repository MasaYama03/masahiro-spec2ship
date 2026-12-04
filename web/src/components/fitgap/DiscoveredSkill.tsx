import type { PortfolioSkill } from "@/types";

interface DiscoveredSkillProps {
  skill: PortfolioSkill;
}

export default function DiscoveredSkill({ skill }: DiscoveredSkillProps) {
  return (
    <div className="text-sm flex items-center gap-2">
      <span className="font-medium">{skill.skill_label}</span>
      <span className="text-muted-foreground">
        {skill.ai_level} ({skill.ai_confidence?.toLowerCase() === "low" ? "low confidence" : "confirmed"})
      </span>
      <span className="text-xs text-muted-foreground">— Not required for this role, may be additive.</span>
    </div>
  );
}
