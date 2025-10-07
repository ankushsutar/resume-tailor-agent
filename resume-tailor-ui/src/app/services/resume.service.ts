import { Injectable } from '@angular/core';
import axios from 'axios';
import { environment } from '../../environments/environment';

@Injectable({ providedIn: 'root' })
export class ResumeService {
  api = environment.apiUrl;

  async uploadResume(file: File) {
    const formData = new FormData();
    formData.append('resume', file);
    const res = await axios.post(`${this.api}/upload-resume`, formData);
    return res.data;
  }

  async extractKeywords(jobDescription: string) {
    const res = await axios.post(`${this.api}/extract-keywords`, { jobDescription });
    return res.data;
  }

  async tailorResume(resumeText: string, keywords: string[]) {
    const res = await axios.post(`${this.api}/tailor-resume`, { resumeText, keywords });
    return res.data;
  }

  async atsScore(tailoredResume: string, jobDescription: string) {
    const res = await axios.post(`${this.api}/ats-score`, { tailoredResume, jobDescription });
    return res.data;
  }

  async exportResume(content: string, format: 'pdf' | 'docx') {
    const res = await axios.post(`${this.api}/export`, { content, format });
    return res.data;
  }

  async checkout(amount: number) {
    const res = await axios.post(`${this.api}/payment/checkout`, { amount, currency: 'INR', gateway: 'razorpay' });
    return res.data;
  }
}
