// Text of the polkit password card (../polkit.qml). `flow` = the fields read from Quickshell's AuthFlow:
// { message, actionId, inputPrompt, supplementaryMessage, supplementaryIsError, failed }.

// PAM's prompt comes as "Password: ": the field's placeholder drops the colon. Empty = "Password".
export function prompt(inputPrompt) {
  const text = (inputPrompt || "").trim().replace(/:$/, "").trim();
  return text || "Password";
}

// Line under the field: PAM's own message first (error or info), else a generic retry after a wrong password.
export function note(flow) {
  const message = (flow.supplementaryMessage || "").trim();
  if (message !== "") return { text: message, error: flow.supplementaryIsError };
  if (flow.failed) return { text: "Wrong password, try again", error: true };
  return { text: "", error: false };
}
