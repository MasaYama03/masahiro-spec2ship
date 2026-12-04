import { afterEach, describe, expect, it } from "vitest";
import { cleanup, render, screen, within } from "@testing-library/react";
import ComparisonTable from "./ComparisonTable";
import type { SkillComparison } from "@/types";

// Spec: assessment/specs/fitgap-contract.md
// Shape copied from what the API sends for one fit/gap comparison row.
const apiRows = [
  { skill_label: "Ruby", skill_id: "sk-1", candidate_level: 2, expected_level: 4, result: "gap", delta: -2, confidence: "high", is_override: true },
  { skill_label: "SQL", skill_id: "sk-2", candidate_level: 3, expected_level: 3, result: "match", delta: 0, confidence: "high", is_override: false },
] as unknown as SkillComparison[];

afterEach(cleanup);

function cellsOf(skill: string) {
  const row = screen.getByText(skill).closest("tr") as HTMLElement;
  return within(row).getAllByRole("cell");
}

describe("ComparisonTable with a row as the API sends it", () => {
  it("shows the candidate level (control)", () => {
    render(<ComparisonTable comparisons={apiRows} />);

    expect(cellsOf("Ruby")[2].textContent).toContain("L2");
  });

  it("shows the required level the vacancy asks for", () => {
    render(<ComparisonTable comparisons={apiRows} />);

    expect(cellsOf("Ruby")[1].textContent).toContain("L4");
    expect(cellsOf("SQL")[1].textContent).toContain("L3");
  });

  it("marks only the overridden rating", () => {
    render(<ComparisonTable comparisons={apiRows} />);

    expect(cellsOf("Ruby")[2].textContent).toContain("✏");
    expect(cellsOf("SQL")[2].textContent).not.toContain("✏");
  });
});
