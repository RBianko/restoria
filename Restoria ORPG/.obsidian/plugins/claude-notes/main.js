const { Plugin } = require("obsidian");

const TASK = "- [ ]  #claude";
const TASK_CURSOR = 6;

module.exports = class ClaudeNotes extends Plugin {
  async onload() {
    this.addCommand({ id: "task", name: "Задача для Claude", icon: "list-todo", editorCallback: (editor) => this.task(editor) });
    this.registerEvent(this.app.workspace.on("editor-menu", (menu, editor) => {
      menu.addItem((item) => item.setTitle("Задача для Claude").setIcon("list-todo").onClick(() => this.task(editor)));
    }));
  }

  task(editor) {
    const line = editor.getCursor("to").line;
    const text = editor.getLine(line);
    if (text.trim() === "") {
      editor.replaceRange(TASK, { line, ch: 0 }, { line, ch: text.length });
      editor.setCursor({ line, ch: TASK_CURSOR });
    } else {
      editor.replaceRange("\n" + TASK, { line, ch: text.length });
      editor.setCursor({ line: line + 1, ch: TASK_CURSOR });
    }
    editor.focus();
  }
};
