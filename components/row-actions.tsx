"use client";
import * as Menu from "@radix-ui/react-dropdown-menu";
import Link from "next/link";
import {IconDots,IconChevronRight} from "@tabler/icons-react";
export function RowActions({label,actions}:{label:string;actions:{label:string;href?:string;onSelect?:()=>void}[]}){return <Menu.Root><Menu.Trigger className="data-row-menu" aria-label={label}><IconDots size={20}/></Menu.Trigger><Menu.Portal><Menu.Content className="bc-menu-content data-row-menu-content" align="end" sideOffset={5} collisionPadding={10}>{actions.map(a=>a.href?<Menu.Item asChild key={a.label}><Link className="bc-menu-item" href={a.href}>{a.label}<IconChevronRight size={14}/></Link></Menu.Item>:<Menu.Item key={a.label} className="bc-menu-item" onSelect={a.onSelect}>{a.label}<IconChevronRight size={14}/></Menu.Item>)}</Menu.Content></Menu.Portal></Menu.Root>}
