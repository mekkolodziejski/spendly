import { Category } from "@/lib/data/models";

/** Maps category icon names to small inline SVG paths (no icon library). */
const ICON_PATHS: Record<string, string> = {
  groceries:
    "M7 4h-2v2h1l1 9a2 2 0 0 0 2 2h6a2 2 0 0 0 2-2l1-9h1V4H7zm3 11V8h1.5v7H10zm3 0V8h1.5v7H13z",
  restaurant:
    "M8 3v7a2 2 0 0 1-1 1.7V21h1.6v-9.3A2 2 0 0 0 9.6 10V3H8zm8 0c-1.7 0-3 1.8-3 4.5 0 2 .8 3.4 2 4V21h1.6V3H16z",
  transport:
    "M6 4a2 2 0 0 0-2 2v9a2 2 0 0 0 2 2l-1 1.5V19h2l1.5-2h7L17 19h2v-1.5L18 16a2 2 0 0 0 2-2V6a2 2 0 0 0-2-2H6zm2 11a1.25 1.25 0 1 1 0-2.5 1.25 1.25 0 0 1 0 2.5zm8 0a1.25 1.25 0 1 1 0-2.5 1.25 1.25 0 0 1 0 2.5zM6 6h12v4H6V6z",
  housing: "M12 3 3 10h2v10h5v-6h4v6h5V10h2L12 3z",
  utilities:
    "M13 2 4 14h6l-1 8 9-12h-6l1-8z",
  entertainment:
    "M12 2a10 10 0 1 0 0 20 10 10 0 0 0 0-20zm-2 6 6 4-6 4V8z",
  health: "M11 4h2v5h5v2h-5v5h-2v-5H6V9h5V4z",
  shopping:
    "M7 4h10l2 6v9a1 1 0 0 1-1 1H6a1 1 0 0 1-1-1v-9l2-6zm1.5 2L7.4 8.5h9.2L15.5 6h-7zM9 11v2h1.5v-2H9zm4.5 0v2H15v-2h-1.5z",
  other:
    "M12 2a10 10 0 1 0 0 20 10 10 0 0 0 0-20zm0 4a2 2 0 1 1 0 4 2 2 0 0 1 0-4zm-2 6h4v8h-4v-8z",
  salary: "M12 3a9 9 0 1 0 0 18 9 9 0 0 0 0-18zm1 4v1.1c1.2.2 2 .9 2.2 2h-1.7c-.2-.5-.7-.8-1.5-.8-.9 0-1.4.4-1.4 1 0 .5.4.8 1.6 1.1 1.9.4 2.9 1.1 2.9 2.6 0 1.3-1 2.2-2.1 2.4V18h-1.6v-1.6c-1.4-.2-2.4-1.1-2.5-2.4h1.8c.1.7.8 1.1 1.7 1.1.9 0 1.5-.4 1.5-1 0-.6-.5-.9-1.7-1.2-1.7-.4-2.7-1-2.7-2.5 0-1.2.9-2.1 2.1-2.3V7H13z",
  freelance:
    "M9.4 5.3 4 12l5.4 6.7 1.6-1.2L6.4 12l4.6-5.5-1.6-1.2zm5.2 0 5.4 6.7-5.4 6.7-1.6-1.2L17.6 12 13 6.5l1.6-1.2z",
  investments:
    "M4 19h16v2H4v-2zm2-4h3v3H6v-3zm4.5-5h3v8h-3v-8zM15 5h3v13h-3V5z",
  otherIncome:
    "M12 3a9 9 0 1 0 0 18 9 9 0 0 0 0-18zm1 4v1.1c1.2.2 2 .9 2.2 2h-1.7c-.2-.5-.7-.8-1.5-.8-.9 0-1.4.4-1.4 1 0 .5.4.8 1.6 1.1 1.9.4 2.9 1.1 2.9 2.6 0 1.3-1 2.2-2.1 2.4V18h-1.6v-1.6c-1.4-.2-2.4-1.1-2.5-2.4h1.8c.1.7.8 1.1 1.7 1.1.9 0 1.5-.4 1.5-1 0-.6-.5-.9-1.7-1.2-1.7-.4-2.7-1-2.7-2.5 0-1.2.9-2.1 2.1-2.3V7H13z",
  circle:
    "M12 2a10 10 0 1 0 0 20 10 10 0 0 0 0-20z",
};

export function categoryIcon(iconName: string): string {
  return ICON_PATHS[iconName] ?? ICON_PATHS.circle;
}

/** Circular badge with the category's color and icon. */
export function CategoryBadge({
  category,
}: {
  category: Pick<Category, "iconName" | "colorHex">;
}) {
  return (
    <span
      className="badge"
      style={{ background: `${category.colorHex}22`, color: category.colorHex }}
    >
      <svg viewBox="0 0 24 24" fill="currentColor" aria-hidden>
        <path d={categoryIcon(category.iconName)} />
      </svg>
    </span>
  );
}