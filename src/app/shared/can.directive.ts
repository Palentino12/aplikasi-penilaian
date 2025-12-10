import { Directive, Input, TemplateRef, ViewContainerRef, inject } from '@angular/core';
import { AccessService } from '../core/access.service';
import { take } from 'rxjs/operators';

@Directive({
  selector: '[can]',
  standalone: true
})
export class CanDirective {
  private tpl = inject(TemplateRef<any>);
  private vcr = inject(ViewContainerRef);
  private access = inject(AccessService);

  @Input('can') set setPerm(code: string) {
    this.vcr.clear();
    if (!code) return;
    this.access.hasPermission(code).pipe(take(1)).subscribe(ok => {
      if (ok) this.vcr.createEmbeddedView(this.tpl);
    });
  }
}
