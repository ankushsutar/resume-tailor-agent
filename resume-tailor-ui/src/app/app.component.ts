import { Component } from '@angular/core';
import { ResumeTailorComponent } from './components/resume-tailor.component';

@Component({
  selector: 'app-root',
  imports: [ResumeTailorComponent],
  templateUrl: './app.component.html',
  styleUrl: './app.component.scss'
})
export class AppComponent {
  title = 'resume-tailor-ui';
}
