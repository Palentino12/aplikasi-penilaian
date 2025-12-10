import { Pipe, PipeTransform } from '@angular/core';
import { PeriodRow } from '../../features/admin/admin.service';

@Pipe({
  name: 'mapToYears',
  standalone: true,
})
export class MapToYearsPipe implements PipeTransform {
  transform(periods: PeriodRow[] | null | undefined): number[] {
    const set = new Set<number>();
    (periods ?? []).forEach(p => set.add(p.year));
    // urut terbaru dulu
    return Array.from(set).sort((a, b) => b - a);
  }
}
