import QtQuick
import QtTest
import "../../../../../../../sway/.config/sway/panels/polkit/agent.mjs" as Agent

// agent.mjs with plain values. Run one function at a time by agent.bats.
TestCase {
  name: "agent"

  function test_prompt() {
    compare(Agent.prompt("Password: "), "Password")
    compare(Agent.prompt("Senha:"), "Senha")
    compare(Agent.prompt(""), "Password")
    compare(Agent.prompt(undefined), "Password")
  }

  function test_note() {
    compare(Agent.note({ supplementaryMessage: "", supplementaryIsError: false, failed: false }), { text: "", error: false })
    compare(Agent.note({ supplementaryMessage: "", supplementaryIsError: false, failed: true }),
            { text: "Wrong password, try again", error: true })
    compare(Agent.note({ supplementaryMessage: "Account locked ", supplementaryIsError: true, failed: true }),
            { text: "Account locked", error: true })
    compare(Agent.note({ supplementaryMessage: "Touch the key", supplementaryIsError: false, failed: false }),
            { text: "Touch the key", error: false })
  }
}
