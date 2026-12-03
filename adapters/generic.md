# محوّلات المحرّرات الأخرى (بلا OpenCode)

الحدث والمجمّع لا يعتمدان على أي وكيل. كل محرّر يضيف **جدولاً فقط**؛ لا يعدّل `event.md`.

## الخطوة المشتركة (لكل المحرّر)
```bash
cd /home/code/coding/agent-automations
./scripts/collect-ci.sh > ci-events.json
# ثم مرّر AGENTS.md + event.md + ci-events.json إلى وكيل المحرّر
```
قاعدة عرض الاقتراحات مشتركة بين كل المحررات: اعرضها **دائماً** كقائمة متعددة الاختيار، واترك المستخدم يضغط لاختيار بعضها أو كلها قبل التنفيذ. المحررات التي لا تدعم الاختيار التفاعلي تعرض القائمة مرقّمة وتنتظر رد المستخدم بأرقام المختارة.

## Claude Code
أضف في `CLAUDE.md` (أو `AGENTS.md` المدعوم): «عند تشغيل مهمة Actions، اقرأ events/ci-failure-watchdog/event.md ونفّذ عقد المستهلك». جدولة: `/loop 5h` أو cron النظام أدناه.

## Cursor
ضع نفس السطر في `.cursorrules` أو `AGENTS.md`، واستخدم Scheduled Agent أو cron النظام لتشغيل الأمر المشترك كل 5 ساعات.

## Gemini CLI
أضف السطر إلى `GEMINI.md`، واستخدم مجدول Gemini CLI أو cron النظام.

## Cron نظام محايد (يعمل مع أي محرّر)
```cron
0 */5 * * * cd /home/code/coding/agent-automations && ./scripts/collect-ci.sh > /tmp/ci-events.json && <agent-cli> -f AGENTS.md "process /tmp/ci-events.json per event.md"
```
استبدل `<agent-cli>` بأداة المحرّر لديك. لا تكتب مفاتيح API في هذا المستودع؛ استخدم متغيرات بيئة/أسرار المنصة.

## بديل GitHub Actions
workflow بـ `cron: "0 */5 * * *"` يشغّل المجمّع ثم يستدعي وكيلك بمفتاح مخزّن في Secrets. هذا الخيار اختياري ويتطلب موافقة صريحة قبل إضافته.
