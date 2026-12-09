/**
 * Hand-rolled SVG charts — no chart library, mirroring the Canvas charts of
 * the Kotlin port. All charts are responsive (viewBox + width 100%).
 */
import { CategorySpending, DailySpending, MonthlyTotals } from "@/lib/domain/financial-calculator";
import { decimalStringFromCents } from "@/lib/core/money";

const FALLBACK_COLORS = [
  "#0A84FF", "#FF9500", "#34C759", "#FF375F", "#BF5AF2",
  "#FFD60A", "#64D2FF", "#FF453A", "#5E5CE6", "#98989D",
];

function colorFor(name: string, colors: Map<string, string>): string {
  const existing = colors.get(name);
  if (existing) return existing;
  const color = FALLBACK_COLORS[colors.size % FALLBACK_COLORS.length];
  colors.set(name, color);
  return color;
}

/** Pie chart of spending by category with a legend. */
export function PieChart({
  slices,
  colorByName,
  format,
}: {
  slices: CategorySpending[];
  colorByName: Map<string, string>;
  format: (cents: number) => string;
}) {
  const total = slices.reduce((sum, s) => sum + s.amountCents, 0);
  if (total === 0) {
    return <p className="empty">No spending data for this period.</p>;
  }
  const size = 200;
  const radius = size / 2;
  let angle = -Math.PI / 2;
  const paths = slices.map((slice) => {
    const sweep = (slice.amountCents / total) * Math.PI * 2;
    const x1 = radius + radius * Math.cos(angle);
    const y1 = radius + radius * Math.sin(angle);
    angle += sweep;
    const x2 = radius + radius * Math.cos(angle);
    const y2 = radius + radius * Math.sin(angle);
    const largeArc = sweep > Math.PI ? 1 : 0;
    const d =
      slices.length === 1
        ? `M ${radius} ${radius - radius} A ${radius} ${radius} 0 1 1 ${radius - 0.01} ${radius - radius} Z`
        : `M ${radius} ${radius} L ${x1} ${y1} A ${radius} ${radius} 0 ${largeArc} 1 ${x2} ${y2} Z`;
    return { d, color: colorFor(slice.categoryName, colorByName) };
  });

  return (
    <div className="pie-row">
      <div className="chart-wrap">
        <svg viewBox={`0 0 ${size} ${size}`} role="img" aria-label="Spending by category">
          {paths.map((p, i) => (
            <path key={i} d={p.d} fill={p.color} stroke="var(--surface)" strokeWidth="1" />
          ))}
        </svg>
      </div>
      <div className="legend">
        {slices.map((slice) => (
          <div key={slice.categoryName} className="legend-row">
            <span
              className="legend-dot"
              style={{ background: colorFor(slice.categoryName, colorByName) }}
            />
            <span className="legend-label">{slice.categoryName}</span>
            <span className="legend-value">{format(slice.amountCents)}</span>
          </div>
        ))}
      </div>
    </div>
  );
}

/** Vertical bar chart of daily spending. */
export function DailyBarChart({
  days,
  format,
}: {
  days: DailySpending[];
  format: (cents: number) => string;
}) {
  if (days.length === 0) {
    return <p className="empty">No spending data for this period.</p>;
  }
  const width = 600;
  const height = 180;
  const padding = { top: 10, bottom: 24, left: 8, right: 8 };
  const innerW = width - padding.left - padding.right;
  const innerH = height - padding.top - padding.bottom;
  const max = Math.max(...days.map((d) => d.amountCents), 1);
  const slot = innerW / days.length;
  const barW = Math.min(slot * 0.7, 28);

  return (
    <div className="chart-wrap">
      <svg viewBox={`0 0 ${width} ${height}`} role="img" aria-label="Daily spending">
        {days.map((day, i) => {
          const h = (day.amountCents / max) * innerH;
          const x = padding.left + i * slot + (slot - barW) / 2;
          const y = padding.top + innerH - h;
          return (
            <g key={day.day}>
              <rect x={x} y={y} width={barW} height={Math.max(h, 1)} rx="3" fill="var(--accent)">
                <title>{`${day.day}: ${format(day.amountCents)}`}</title>
              </rect>
              {(i % Math.ceil(days.length / 10) === 0 || i === days.length - 1) && (
                <text
                  x={x + barW / 2}
                  y={height - 8}
                  textAnchor="middle"
                  fontSize="10"
                  fill="var(--text-2)"
                >
                  {day.day.slice(8)}
                </text>
              )}
            </g>
          );
        })}
        <line
          x1={padding.left}
          x2={width - padding.right}
          y1={padding.top + innerH}
          y2={padding.top + innerH}
          stroke="var(--border)"
        />
      </svg>
    </div>
  );
}

/** Grouped bars: income vs expenses per month. */
export function MonthlyGroupedBarChart({
  totals,
  format,
}: {
  totals: MonthlyTotals[];
  format: (cents: number) => string;
}) {
  const width = 600;
  const height = 200;
  const padding = { top: 14, bottom: 26, left: 8, right: 8 };
  const innerW = width - padding.left - padding.right;
  const innerH = height - padding.top - padding.bottom;
  const max = Math.max(
    ...totals.flatMap((t) => [t.incomeCents, t.expensesCents]),
    1,
  );
  const slot = innerW / Math.max(totals.length, 1);
  const barW = Math.min(slot * 0.3, 26);

  return (
    <div className="chart-wrap">
      <svg viewBox={`0 0 ${width} ${height}`} role="img" aria-label="Income vs expenses">
        {totals.map((t, i) => {
          const center = padding.left + i * slot + slot / 2;
          const incomeH = (t.incomeCents / max) * innerH;
          const expenseH = (t.expensesCents / max) * innerH;
          return (
            <g key={t.period.title}>
              <rect
                x={center - barW - 2}
                y={padding.top + innerH - incomeH}
                width={barW}
                height={Math.max(incomeH, 1)}
                rx="3"
                fill="var(--income)"
              >
                <title>{`${t.period.title} income: ${format(t.incomeCents)}`}</title>
              </rect>
              <rect
                x={center + 2}
                y={padding.top + innerH - expenseH}
                width={barW}
                height={Math.max(expenseH, 1)}
                rx="3"
                fill="var(--expense)"
              >
                <title>{`${t.period.title} expenses: ${format(t.expensesCents)}`}</title>
              </rect>
              <text
                x={center}
                y={height - 8}
                textAnchor="middle"
                fontSize="10"
                fill="var(--text-2)"
              >
                {t.period.title.slice(0, 3)}
              </text>
            </g>
          );
        })}
        <line
          x1={padding.left}
          x2={width - padding.right}
          y1={padding.top + innerH}
          y2={padding.top + innerH}
          stroke="var(--border)"
        />
      </svg>
      <div className="legend" style={{ flexDirection: "row", gap: 16 }}>
        <span className="legend-row">
          <span className="legend-dot" style={{ background: "var(--income)" }} />
          <span className="legend-label">Income</span>
        </span>
        <span className="legend-row">
          <span className="legend-dot" style={{ background: "var(--expense)" }} />
          <span className="legend-label">Expenses</span>
        </span>
      </div>
    </div>
  );
}

/** Line chart of the running balance over the last N days. */
export function BalanceLineChart({
  points,
  format,
}: {
  /** (ISO date, balance in cents) pairs, chronological. */
  points: Array<{ day: string; balanceCents: number }>;
  format: (cents: number) => string;
}) {
  if (points.length < 2) {
    return <p className="empty">Not enough data for a trend.</p>;
  }
  const width = 600;
  const height = 180;
  const padding = { top: 12, bottom: 24, left: 8, right: 8 };
  const innerW = width - padding.left - padding.right;
  const innerH = height - padding.top - padding.bottom;
  const values = points.map((p) => p.balanceCents);
  const min = Math.min(...values, 0);
  const max = Math.max(...values, 1);
  const span = max - min || 1;
  const step = innerW / (points.length - 1);
  const yOf = (cents: number) =>
    padding.top + innerH - ((cents - min) / span) * innerH;

  const path = points
    .map((p, i) => `${i === 0 ? "M" : "L"} ${padding.left + i * step} ${yOf(p.balanceCents)}`)
    .join(" ");
  const area = `${path} L ${padding.left + innerW} ${padding.top + innerH} L ${padding.left} ${padding.top + innerH} Z`;
  const zeroY = yOf(0);

  return (
    <div className="chart-wrap">
      <svg viewBox={`0 0 ${width} ${height}`} role="img" aria-label="Balance trend">
        <path d={area} fill="var(--accent-soft)" />
        <path d={path} fill="none" stroke="var(--accent)" strokeWidth="2" />
        {min < 0 && (
          <line
            x1={padding.left}
            x2={width - padding.right}
            y1={zeroY}
            y2={zeroY}
            stroke="var(--border)"
            strokeDasharray="4 4"
          />
        )}
        <text x={padding.left} y={padding.top - 2} fontSize="10" fill="var(--text-2)">
          {format(max)}
        </text>
        <text x={padding.left} y={height - 8} fontSize="10" fill="var(--text-2)">
          {points[0].day}
        </text>
        <text
          x={width - padding.right}
          y={height - 8}
          textAnchor="end"
          fontSize="10"
          fill="var(--text-2)"
        >
          {points[points.length - 1].day}
        </text>
      </svg>
    </div>
  );
}

/** Top categories as progress rows. */
export function TopCategoriesChart({
  slices,
  colorByName,
  format,
}: {
  slices: CategorySpending[];
  colorByName: Map<string, string>;
  format: (cents: number) => string;
}) {
  if (slices.length === 0) {
    return <p className="empty">No spending data for this period.</p>;
  }
  const max = slices[0].amountCents || 1;
  return (
    <div className="legend">
      {slices.slice(0, 8).map((slice) => (
        <div key={slice.categoryName} className="legend-row">
          <span
            className="legend-dot"
            style={{ background: colorFor(slice.categoryName, colorByName) }}
          />
          <span className="legend-label">{slice.categoryName}</span>
          <span className="legend-value">{format(slice.amountCents)}</span>
        </div>
      ))}
    </div>
  );
}

/** Re-export so callers can format plain amounts consistently. */
export { decimalStringFromCents };