"use client";

import { useState, useTransition } from "react";
import { useRouter } from "next/navigation";
import { Category } from "@/lib/data/models";
import { TransactionType } from "@/lib/domain/models";
import {
  deleteCategoryAction,
  saveCategoryAction,
} from "@/app/actions";
import { CategoryBadge } from "@/components/CategoryBadge";

const COLOR_PALETTE = [
  "#34C759", "#FF9500", "#0A84FF", "#BF5AF2", "#FFD60A",
  "#FF375F", "#FF453A", "#5E5CE6", "#64D2FF", "#30D158",
  "#98989D", "#0A84FF",
];

const ICON_CHOICES = [
  "groceries", "restaurant", "transport", "housing", "utilities",
  "entertainment", "health", "shopping", "other", "salary",
  "freelance", "investments", "otherIncome", "circle",
];

function CategoryDialog({
  category,
  onClose,
}: {
  category: Category | null;
  onClose: () => void;
}) {
  const router = useRouter();
  const [pending, startTransition] = useTransition();
  const [error, setError] = useState<string | null>(null);
  const [name, setName] = useState(category?.name ?? "");
  const [type, setType] = useState<TransactionType>(
    category?.type ?? TransactionType.EXPENSE,
  );
  const [iconName, setIconName] = useState(
    category?.iconName ?? "circle",
  );
  const [colorHex, setColorHex] = useState(
    category?.colorHex ?? COLOR_PALETTE[2],
  );

  function submit(e: React.FormEvent) {
    e.preventDefault();
    setError(null);
    startTransition(async () => {
      const result = await saveCategoryAction({
        id: category?.id ?? null,
        name,
        iconName,
        colorHex,
        type,
      });
      if (result.ok) {
        onClose();
        router.refresh();
      } else {
        setError(result.error);
      }
    });
  }

  return (
    <div className="dialog-backdrop" onClick={onClose}>
      <form className="dialog" onClick={(e) => e.stopPropagation()} onSubmit={submit}>
        <h2>{category ? "Edit category" : "New category"}</h2>

        <div className="field">
          <label htmlFor="cat-name">Name</label>
          <input
            id="cat-name"
            className="input"
            value={name}
            onChange={(e) => setName(e.target.value)}
            autoFocus
          />
        </div>

        <div className="segmented">
          <button
            type="button"
            className={type === TransactionType.EXPENSE ? "active" : ""}
            onClick={() => setType(TransactionType.EXPENSE)}
          >
            Expense
          </button>
          <button
            type="button"
            className={type === TransactionType.INCOME ? "active" : ""}
            onClick={() => setType(TransactionType.INCOME)}
          >
            Income
          </button>
        </div>

        <div className="field">
          <label>Icon</label>
          <div className="chips">
            {ICON_CHOICES.map((icon) => (
              <button
                key={icon}
                type="button"
                className={`chip${iconName === icon ? " active" : ""}`}
                onClick={() => setIconName(icon)}
              >
                {icon}
              </button>
            ))}
          </div>
        </div>

        <div className="field">
          <label>Color</label>
          <div className="swatches">
            {COLOR_PALETTE.map((color) => (
              <button
                key={color}
                type="button"
                aria-label={`Color ${color}`}
                className={`swatch${colorHex === color ? " active" : ""}`}
                style={{ background: color }}
                onClick={() => setColorHex(color)}
              />
            ))}
          </div>
        </div>

        <div style={{ display: "flex", alignItems: "center", gap: 10 }}>
          <CategoryBadge category={{ iconName, colorHex }} />
          <span className="text-muted">Preview</span>
        </div>

        {error && <p className="error-text">{error}</p>}

        <div className="dialog-actions">
          <button type="button" className="btn" onClick={onClose}>
            Cancel
          </button>
          <button type="submit" className="btn btn-primary" disabled={pending}>
            {pending ? "Saving…" : "Save"}
          </button>
        </div>
      </form>
    </div>
  );
}

export function CategoriesClient({
  categories,
  usage,
}: {
  categories: Category[];
  usage: Record<string, number>;
}) {
  const router = useRouter();
  const [pending, startTransition] = useTransition();
  const [error, setError] = useState<string | null>(null);
  const [editing, setEditing] = useState<Category | null>(null);
  const [adding, setAdding] = useState(false);

  function remove(category: Category) {
    if (!confirm(`Delete category "${category.name}"?`)) return;
    setError(null);
    startTransition(async () => {
      const result = await deleteCategoryAction(category.id);
      if (!result.ok) setError(result.error);
      else router.refresh();
    });
  }

  const sections: Array<[string, TransactionType]> = [
    ["Expenses", TransactionType.EXPENSE],
    ["Income", TransactionType.INCOME],
  ];

  return (
    <>
      <div style={{ display: "flex", justifyContent: "flex-end" }}>
        <button className="btn btn-primary" onClick={() => setAdding(true)}>
          + New category
        </button>
      </div>
      {error && <p className="error-text">{error}</p>}

      {sections.map(([title, type]) => (
        <div className="card" key={title}>
          <h2>{title}</h2>
          <div className="row-list">
            {categories
              .filter((c) => c.type === type)
              .map((category) => (
                <div className="row-item" key={category.id}>
                  <CategoryBadge category={category} />
                  <span className="row-main">
                    <span className="row-title">{category.name}</span>
                    <br />
                    <span className="row-sub">
                      {category.isSystem
                        ? "System"
                        : `Custom · used by ${usage[category.id] ?? 0} transactions`}
                    </span>
                  </span>
                  {!category.isSystem && (
                    <>
                      <button className="btn" onClick={() => setEditing(category)}>
                        Edit
                      </button>
                      <button
                        className="btn btn-danger"
                        disabled={pending || (usage[category.id] ?? 0) > 0}
                        title={
                          (usage[category.id] ?? 0) > 0
                            ? "Category is in use"
                            : undefined
                        }
                        onClick={() => remove(category)}
                      >
                        Delete
                      </button>
                    </>
                  )}
                </div>
              ))}
          </div>
        </div>
      ))}

      {adding && (
        <CategoryDialog category={null} onClose={() => setAdding(false)} />
      )}
      {editing && (
        <CategoryDialog category={editing} onClose={() => setEditing(null)} />
      )}
    </>
  );
}