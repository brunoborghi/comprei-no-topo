import { handle } from "./logic.js";

export default {
  fetch(request, env, ctx) {
    return handle(request, env, { ctx });
  },
};
