import { afterEach, describe, expect, it } from "vitest";
import { cleanup, render, screen } from "@testing-library/react";
import DiscoveredSkill from "./DiscoveredSkill";
import type { PortfolioSkill } from "@/types";

// Spec: assessment/specs/discovered-skills-card.md
// Shape copied from what the API sends: the level is an integer.
function skillFrom(level: number, confidence: string) {
  return {
    id: 1, skill_label: "Micro-frontends", is_discovered: true, ai_level: level,
    ai_confidence: confidence, evidence: [], competency_summary: "",
  } as unknown as PortfolioSkill;
}

afterEach(cleanup);

describe("DiscoveredSkill", () => {
  it("names the skill (control)", () => {
    render(<DiscoveredSkill skill={skillFrom(2, "high")} />);

    expect(screen.getByText("Micro-frontends")).toBeTruthy();
  });

  it("shows the level as a label", () => {
    render(<DiscoveredSkill skill={skillFrom(2, "high")} />);

    expect(screen.getByText(/L2/)).toBeTruthy();
  });

  it("confirms only high confidence", () => {
    render(<DiscoveredSkill skill={skillFrom(2, "high")} />);

    expect(screen.getByText(/confirmed/)).toBeTruthy();
  });

  it("does not call medium confidence confirmed", () => {
    render(<DiscoveredSkill skill={skillFrom(2, "medium")} />);

    expect(screen.queryByText(/confirmed/)).toBeNull();
    expect(screen.getByText(/medium confidence/)).toBeTruthy();
  });
});
