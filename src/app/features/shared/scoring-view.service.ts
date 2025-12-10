// src/app/features/shared/scoring-view.service.ts
import { Injectable } from '@angular/core';

/** Item datar yang digunakan di seluruh tampilan scoring */
export interface FlatScoringItem {
  source: 'fixed' | 'custom';
  aspect_id: string;
  subaspect_id?: string | null;
  dynamic_id?: string | null;
  name: string;
  description: string | null;
  weight: number;
  score_self: number | null;
  comment_self: string | null;
}

/** Group per-aspek (generic, default = FlatScoringItem) */
export interface GroupedAspect<T extends FlatScoringItem = FlatScoringItem> {
  aspect_id: string;
  name: string;
  aspect_weight: number;
  order_index?: number;
  items: T[];
}

@Injectable({ providedIn: 'root' })
export class ScoringViewService {

  /** Clamp skor 0..5 (null tetap null) */
  clampScoreField(v: number | null | undefined): number | null {
    if (v === null || v === undefined) return null;
    let n = Number(v);
    if (Number.isNaN(n)) return null;
    if (n < 0) n = 0;
    if (n > 5) n = 5;
    return n;
  }

  /** Hitung progres berbasis bobot */
  completion<T extends FlatScoringItem>(aspects: GroupedAspect<T>[]): number {
    let total = 0;
    let filled = 0;
    for (const a of aspects) {
      for (const it of a.items) {
        const w = Number(it.weight || 0);
        total += w;
        if (it.score_self != null && !Number.isNaN(it.score_self)) {
          filled += w;
        }
      }
    }
    return total > 0 ? (filled / total) * 100 : 0;
  }

  /**
   * Kelompokkan flat items per-aspek.
   * `opts.carry` boleh dipakai untuk menyuntikkan field tambahan ke objek aspek.
   */
  groupByAspect<T extends FlatScoringItem>(
    flat: T[],
    aspectMeta: Record<string, { name: string; weight: number; order_index?: number }>,
    opts?: { carry?: Partial<GroupedAspect<T>> }
  ): GroupedAspect<T>[] {
    const map = new Map<string, GroupedAspect<T>>();

    for (const it of flat) {
      const meta = aspectMeta[it.aspect_id] || { name: '', weight: 0, order_index: 0 };
      if (!map.has(it.aspect_id)) {
        map.set(
          it.aspect_id,
          {
            aspect_id: it.aspect_id,
            name: meta.name,
            aspect_weight: meta.weight,
            order_index: meta.order_index,
            items: [] as T[],
            ...(opts?.carry || {}),
          }
        );
      }
      map.get(it.aspect_id)!.items.push(it);
    }

    return Array.from(map.values()).sort((a, b) => (a.order_index || 0) - (b.order_index || 0));
  }

  /** Flatten kembali jika diperlukan */
  flattenGrouped<T extends FlatScoringItem>(grouped: GroupedAspect<T>[]): T[] {
    const out: T[] = [];
    for (const a of grouped) for (const it of a.items) out.push(it);
    return out;
  }
}

/* ---------- Helper re-exports agar enak dipakai di komponen ---------- */
export const clampScoreField = (svc: ScoringViewService, v: number | null | undefined) =>
  svc.clampScoreField(v);

export const completion = <T extends FlatScoringItem>(svc: ScoringViewService, aspects: GroupedAspect<T>[]) =>
  svc.completion(aspects);

export const groupByAspect = <T extends FlatScoringItem>(
  svc: ScoringViewService,
  flat: T[],
  meta: Record<string, { name: string; weight: number; order_index?: number }>,
  opts?: { carry?: Partial<GroupedAspect<T>> }
) => svc.groupByAspect(flat, meta, opts);

export const flattenGrouped = <T extends FlatScoringItem>(svc: ScoringViewService, grouped: GroupedAspect<T>[]) =>
  svc.flattenGrouped(grouped);
