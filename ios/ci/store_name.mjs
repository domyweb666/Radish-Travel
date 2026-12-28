// 看或改 App Store Connect 後台的 app 名字。只碰「名字」一欄，副標、說明、價格都不動。
// STORE_NAME 填 list 只列出來不改；填別的就把還能編輯的那一份、每個語言的名字都改成它。
// 名字被別人用掉時 Apple 會回錯，這裡照樣丟出來。
import { ascClient, env } from "./asc_api.mjs";

const call = ascClient();
const bundleId = env("BUNDLE_ID");
const wanted = env("STORE_NAME");

const apps = await call("GET", `/v1/apps?filter[bundleId]=${encodeURIComponent(bundleId)}`);
const app = apps.data.find((a) => a.attributes.bundleId === bundleId);
if (!app) throw new Error(`App Store Connect 找不到 bundle id ${bundleId}`);
console.log(`app：${app.attributes.name}｜主要語言 ${app.attributes.primaryLocale}`);

const LOCKED = ["READY_FOR_DISTRIBUTION", "READY_FOR_SALE", "ACCEPTED", "IN_REVIEW", "WAITING_FOR_REVIEW"];

async function show() {
  const infos = await call("GET", `/v1/apps/${app.id}/appInfos`);
  const rows = [];
  for (const info of infos.data) {
    const state = info.attributes.state ?? info.attributes.appStoreState;
    const list = await call("GET", `/v1/appInfos/${info.id}/appInfoLocalizations`);
    for (const one of list.data) {
      const { locale, name, subtitle } = one.attributes;
      console.log(`${state}｜${locale}｜名字「${name}」｜副標「${subtitle ?? ""}」`);
      rows.push({ id: one.id, state, locale, name });
    }
  }
  return rows;
}

const rows = await show();
if (wanted !== "list") {
  const open = rows.filter((r) => !LOCKED.includes(r.state) && r.name !== wanted);
  if (open.length === 0) console.log("沒有要改的");
  for (const row of open) {
    await call("PATCH", `/v1/appInfoLocalizations/${row.id}`, {
      data: { type: "appInfoLocalizations", id: row.id, attributes: { name: wanted } },
    });
    console.log(`改好 ${row.locale}：「${row.name}」→「${wanted}」`);
  }
  console.log("改完再讀一次：");
  await show();
}
