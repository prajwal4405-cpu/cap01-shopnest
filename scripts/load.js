// k6 run -e BASE_URL=http://HOST -e TOKEN=<customer C-1001 token> -e RATE=20 -e DURATION=5m scripts/load.js
import http from 'k6/http';
import { check } from 'k6';
export const options = {
  scenarios: { steady: { executor: 'constant-arrival-rate', rate: Number(__ENV.RATE || 20), timeUnit: '1s',
    duration: __ENV.DURATION || '5m', preAllocatedVUs: 20, maxVUs: 100 } },
  thresholds: { http_req_failed: ['rate<0.02'] },
};
export default function () {
  const r = http.get(`${__ENV.BASE_URL}/orders/O-5001`, { headers: { Authorization: `Bearer ${__ENV.TOKEN}` } });
  check(r, { 'status 200': (x) => x.status === 200 });
}
