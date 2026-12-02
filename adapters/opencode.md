# محوّل OpenCode

هذا الملف خاص بـ OpenCode وحده. تعريف الحدث نفسه في `events/ci-failure-watchdog/event.md` لا يتغير.

## التسجيل (كل 5 ساعات)
أنشئ أتمتة من نوع `prompt` تشير إلى الملفات المشتركة:

```js
tools.automation.create({
  name: "مراقب Actions — إصلاح آمن كل 5 ساعات",
  trigger: { type: "every", every: "5 hours", tz: "Africa/Cairo" },
  action: {
    type: "prompt",
    prompt: "أنت وكيل أتمتة. اقرأ /home/code/coding/agent-automations/AGENTS.md ثم events/ci-failure-watchdog/event.md، وشغّل scripts/collect-ci.sh، ونفّذ عقد المستهلك: صنّف الأحداث، وأصلح الفشل الكودي الآمن فوراً في worktree منفصل وفرع fix/ مع تحقق وcommit ذري، وأبلغ بالنتائج. لا فروع محمية، لا prod، لا force-push، لا PR، لا تعديل أسرار أو workflows بلا سبب."
  }
});
```

## الاستبدال
إن وُجدت أتمتة قديمة بنفس الغرض (مثلاً كل 3 ساعات)، احذفها بـ `tools.automation.delete({ id: "<old-id>" })` بعد إنشاء الجديدة وتأكيد تشغيلها، حتى لا يتكرر العمل.

## التحقق
`tools.automation.list()` يجب أن يُظهر أتمتة واحدة نشطة بـ `every: "5 hours"`.
