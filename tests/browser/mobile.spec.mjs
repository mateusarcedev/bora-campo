import {test,expect} from "@playwright/test";
for(const width of [390,768,1440]){
 test("demo responsive "+width,async({page})=>{
  await page.setViewportSize({width,height:width===390?844:900});
  const errors=[];page.on("pageerror",e=>errors.push(e.message));
  await page.goto("/demo");await expect(page.getByRole("heading",{name:"Visão geral",exact:true})).toBeVisible();
  async function noOverflow(){expect(await page.evaluate(()=>document.documentElement.scrollWidth<=window.innerWidth+2)).toBe(true)}
  async function nav(label){const toggle=page.locator(".owner-menu-toggle");if(await toggle.isVisible()&&await toggle.getAttribute("aria-expanded")!=="true")await toggle.click();await page.getByRole("navigation",{name:"Menu da demonstração"}).getByRole("button",{name:label,exact:true}).click()}
  await noOverflow();await nav("Alunos");await expect(page.getByRole("heading",{name:"Matrículas",exact:true})).toBeVisible();await noOverflow();
  if(width===390)await expect(page.getByRole("combobox",{name:"Ordenar registros"})).toBeVisible();
  await nav("Turmas");await page.getByRole("button",{name:"+ Nova turma",exact:true}).click();await expect(page.getByRole("dialog",{name:"Nova turma"})).toBeVisible();
  await expect(page.getByRole("dialog",{name:"Nova turma"}).getByText("Capacidade",{exact:true})).toBeVisible();await page.getByRole("button",{name:"Fechar",exact:true}).click();await expect(page.getByRole("dialog",{name:"Nova turma"})).toHaveCount(0);
  await nav("Agenda");await noOverflow();
  if(width===390){await expect(page.locator(".bc-mobile-agenda")).toBeVisible();await expect(page.locator(".demo-agenda-scroll")).toBeHidden();await page.locator(".bc-mobile-agenda").getByRole("button",{name:"Nova reserva",exact:true}).first().click()}else{await page.getByRole("button",{name:"+ Nova reserva",exact:true}).click()}
  const dialog=page.getByRole("dialog",{name:"Nova reserva manual"});await expect(dialog).toBeVisible();await dialog.getByRole("combobox").click();await expect(page.getByRole("listbox")).toBeVisible();await page.keyboard.press("Escape");await expect(dialog).toBeVisible();await page.keyboard.press("Escape");await expect(dialog).toHaveCount(0);
  expect(errors).toEqual([]);
 });
}
