// B5 / B2.6: k6 load test to drive CPU up and make the HorizontalPodAutoscaler
// spawn replicas live ("the room leans in" moment).
//   docker run --rm -i --network host -e TARGET=http://localhost:8080 \
//     grafana/k6 run - < loadtest/load-test.js
// Watch it scale:  kubectl get hpa -w   /   kubectl get pods -w
import http from 'k6/http';
import { check, sleep } from 'k6';

export const options = {
  stages: [
    { duration: '30s', target: 20 },  // ramp up
    { duration: '1m',  target: 50 },  // sustained load -> HPA scales out
    { duration: '30s', target: 0 },   // ramp down -> HPA scales back in
  ],
  thresholds: {
    http_req_duration: ['p(95)<1500'],
  },
};

const BASE = __ENV.TARGET || 'http://localhost:8080';

export default function () {
  // Any authenticated endpoint generates real work (JWT filter + DB). A 401 is
  // expected without a token — we're generating CPU load, not asserting authz here.
  const res = http.get(`${BASE}/api/v1/parking/slots`);
  check(res, { 'responded': (r) => r.status === 200 || r.status === 401 || r.status === 403 });
  sleep(0.3);
}
