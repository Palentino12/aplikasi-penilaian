import { ComponentFixture, TestBed } from '@angular/core/testing';

import { CustomSubaspectDialogDialog } from './custom-subaspect.dialog.dialog';

describe('CustomSubaspectDialogDialog', () => {
  let component: CustomSubaspectDialogDialog;
  let fixture: ComponentFixture<CustomSubaspectDialogDialog>;

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [CustomSubaspectDialogDialog]
    })
    .compileComponents();

    fixture = TestBed.createComponent(CustomSubaspectDialogDialog);
    component = fixture.componentInstance;
    fixture.detectChanges();
  });

  it('should create', () => {
    expect(component).toBeTruthy();
  });
});
