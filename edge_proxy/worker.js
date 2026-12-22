// Stable HTTPS front door for the EC2 backend (no domain needed).
const ORIGIN = "http://ec2-3-108-125-92.ap-south-1.compute.amazonaws.com:5000";
export default {
  async fetch(request) {
    const url = new URL(request.url);
    return fetch(new Request(ORIGIN + url.pathname + url.search, request));
  },
};
