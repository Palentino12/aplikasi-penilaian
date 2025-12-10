import { ComponentFixture, TestBed } from '@angular/core/testing';

import { AdminNonstaffComponent } from './admin-nonstaff.component';

describe('AdminNonstaffComponent', () => {
  let component: AdminNonstaffComponent;
  let fixture: ComponentFixture<AdminNonstaffComponent>;

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [AdminNonstaffComponent]
    })
    .compileComponents();

    fixture = TestBed.createComponent(AdminNonstaffComponent);
    component = fixture.componentInstance;
    fixture.detectChanges();
  });

  it('should create', () => {
    expect(component).toBeTruthy();
  });
});
