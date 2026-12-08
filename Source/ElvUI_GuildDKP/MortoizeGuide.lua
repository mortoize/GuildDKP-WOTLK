-- Generated help index. Body strings are in the optional documentation addon.
local L=_G["ElvUI_GuildDKP_DocumentationLocale"]
L.guide={order={"installation","management-roles","management-rewards","management-consumables","management-auction","management-ledger","management-queries","management-finance","management-test","management-profiles","management-sharing","management-lootvariants","management-navigation","bidder","loot-master","localization"},locales={}}
L.guideDataAddon="ElvUI_GuildDKP_Documentation"
L.guideState="not-ready"
function L:EnsureGuide()
 if self.guideDataReady then self.guideState="ready";return true end
 if self.guideState=="loading"or self.guideState=="error"then return false end
 if InCombatLockdown and InCombatLockdown()then return false end
 self.guideState="loading"
 local ok,reason
 if LoadAddOn then
  local success,value,err=pcall(LoadAddOn,self.guideDataAddon)
  ok=success and value;reason=success and err or value
 end
 if ok and self.guideDataReady then self.guideState="ready";self.guideError=nil;return true end
 self.guideState="error";self.guideError=tostring(reason or"MISSING");return false
end
local function page(code,id,title)
 return setmetatable({title=title},{__index=function(t,key)
  if key~="text"then return end
  if not L:EnsureGuide()then
   return (L.TextID and L:TextID("HELP")or"Help")..": "..L.guideDataAddon.." ("..tostring(L.guideError or"combat")..")"
  end
  local selected=L.guideBodies[code]or{}
  local value=selected[id]or(L.guideBodies.enUS or{})[id]or""
  rawset(t,"text",value);return value
 end})
end
L.guide.locales["enUS"]={
 ["installation"]=page("enUS","installation","Installation and updates"),
 ["management-roles"]=page("enUS","management-roles","Roles and starting"),
 ["management-rewards"]=page("enUS","management-rewards","Raid matrix and success"),
 ["management-consumables"]=page("enUS","management-consumables","Potions, elixirs and flasks"),
 ["management-auction"]=page("enUS","management-auction","Auction controls"),
 ["management-ledger"]=page("enUS","management-ledger","Loot, bags and delivery"),
 ["management-queries"]=page("enUS","management-queries","Whispers and bank links"),
 ["management-finance"]=page("enUS","management-finance","Maintenance and recovery"),
 ["management-test"]=page("enUS","management-test","Testing and quick access"),
 ["management-profiles"]=page("enUS","management-profiles","Loot matrix and queue"),
 ["management-sharing"]=page("enUS","management-sharing","Profile export, import and sharing"),
 ["management-lootvariants"]=page("enUS","management-lootvariants","Item variants and no disenchanter"),
 ["management-navigation"]=page("enUS","management-navigation","Configuration menu tree"),
 ["bidder"]=page("enUS","bidder","Bidder"),
 ["loot-master"]=page("enUS","loot-master","Loot Master"),
 ["localization"]=page("enUS","localization","Languages and the EC guide"),
}
L.guide.locales["huHU"]={
 ["installation"]=page("huHU","installation","Telepítés és frissítés"),
 ["management-roles"]=page("huHU","management-roles","Szerepek és indítás"),
 ["management-rewards"]=page("huHU","management-rewards","Raidmátrix és siker"),
 ["management-consumables"]=page("huHU","management-consumables","Potion, elixir és flask"),
 ["management-auction"]=page("huHU","management-auction","Licitvezérlés"),
 ["management-ledger"]=page("huHU","management-ledger","Loot, táska és átadás"),
 ["management-queries"]=page("huHU","management-queries","Whisper és bankkötés"),
 ["management-finance"]=page("huHU","management-finance","Karbantartás és helyreállítás"),
 ["management-test"]=page("huHU","management-test","Teszt és gyors elérés"),
 ["management-profiles"]=page("huHU","management-profiles","Lootmátrix és feldolgozási sor"),
 ["management-sharing"]=page("huHU","management-sharing","Sablonok exportja, importja és megosztása"),
 ["management-lootvariants"]=page("huHU","management-lootvariants","Itemváltozatok és disenchanter nélkül"),
 ["management-navigation"]=page("huHU","management-navigation","Konfigurációs menüfa"),
 ["bidder"]=page("huHU","bidder","Licitáló"),
 ["loot-master"]=page("huHU","loot-master","Loot Master"),
 ["localization"]=page("huHU","localization","Nyelvek és az EC súgó"),
}
L.guide.locales["deDE"]={
 ["installation"]=page("deDE","installation","Installation und Aktualisierungen"),
 ["management-roles"]=page("deDE","management-roles","Rollen und Start"),
 ["management-rewards"]=page("deDE","management-rewards","Raid Matrix und Erfolg"),
 ["management-consumables"]=page("deDE","management-consumables","Tränke, Elixiere und Flaschen"),
 ["management-auction"]=page("deDE","management-auction","Auktionskontrollen"),
 ["management-ledger"]=page("deDE","management-ledger","Beute, Beutel und Lieferung"),
 ["management-queries"]=page("deDE","management-queries","Flüstern und Bankverbindungen"),
 ["management-finance"]=page("deDE","management-finance","Instandhaltung und Einziehung"),
 ["management-test"]=page("deDE","management-test","Testen und Schnellzugriff"),
 ["management-profiles"]=page("deDE","management-profiles","Loot Matrix und Warteschlange"),
 ["management-sharing"]=page("deDE","management-sharing","Profil Export, Import und Sharing"),
 ["management-lootvariants"]=page("deDE","management-lootvariants","Item-Varianten und kein Disenchanter"),
 ["management-navigation"]=page("deDE","management-navigation","Konfigurationsmenübaum"),
 ["bidder"]=page("deDE","bidder","Bieter"),
 ["loot-master"]=page("deDE","loot-master","Beutemeister"),
 ["localization"]=page("deDE","localization","Sprachen und der EG-Leitfaden"),
}
L.guide.locales["frFR"]={
 ["installation"]=page("frFR","installation","Installation et mises à jour"),
 ["management-roles"]=page("frFR","management-roles","Rôles et démarrage"),
 ["management-rewards"]=page("frFR","management-rewards","Matrice de raids et succès"),
 ["management-consumables"]=page("frFR","management-consumables","Potions, élixirs et flacons"),
 ["management-auction"]=page("frFR","management-auction","Contrôle des enchères"),
 ["management-ledger"]=page("frFR","management-ledger","Sacs, sacs et livraison"),
 ["management-queries"]=page("frFR","management-queries","Whispers et liens bancaires"),
 ["management-finance"]=page("frFR","management-finance","Entretien et récupération"),
 ["management-test"]=page("frFR","management-test","Tests et accès rapide"),
 ["management-profiles"]=page("frFR","management-profiles","Matrice de pointes et file d'attente"),
 ["management-sharing"]=page("frFR","management-sharing","Profil exportation, importation et partage"),
 ["management-lootvariants"]=page("frFR","management-lootvariants","Variantes d'articles et pas de désenchantement"),
 ["management-navigation"]=page("frFR","management-navigation","Arbre de menus de configuration"),
 ["bidder"]=page("frFR","bidder","Enchérisseur"),
 ["loot-master"]=page("frFR","loot-master","Maître de butin"),
 ["localization"]=page("frFR","localization","Les langues et le guide de la CE"),
}
L.guide.locales["esES"]={
 ["installation"]=page("esES","installation","Instalación y actualizaciones"),
 ["management-roles"]=page("esES","management-roles","Funciones y comienzos"),
 ["management-rewards"]=page("esES","management-rewards","Matriz y éxito de la raid"),
 ["management-consumables"]=page("esES","management-consumables","Pociones, elixirs y frascos"),
 ["management-auction"]=page("esES","management-auction","Controles de la subasta"),
 ["management-ledger"]=page("esES","management-ledger","Carga, bolsas y entrega"),
 ["management-queries"]=page("esES","management-queries","Whispers y enlaces bancarios"),
 ["management-finance"]=page("esES","management-finance","Mantenimiento y recuperación"),
 ["management-test"]=page("esES","management-test","Pruebas y acceso rápido"),
 ["management-profiles"]=page("esES","management-profiles","Matriz de asignación y cola"),
 ["management-sharing"]=page("esES","management-sharing","Exportación, importación y distribución de perfiles"),
 ["management-lootvariants"]=page("esES","management-lootvariants","Variaciones de elementos y sin disencantador"),
 ["management-navigation"]=page("esES","management-navigation","Árbol de menú de configuración"),
 ["bidder"]=page("esES","bidder","Bidder"),
 ["loot-master"]=page("esES","loot-master","Maestro de asignación"),
 ["localization"]=page("esES","localization","Idiomas y guía de la CE"),
}
L.guide.locales["esMX"]={
 ["installation"]=page("esMX","installation","Instalación y actualizaciones"),
 ["management-roles"]=page("esMX","management-roles","Funciones y comienzos"),
 ["management-rewards"]=page("esMX","management-rewards","Matriz y éxito de la raid"),
 ["management-consumables"]=page("esMX","management-consumables","Pociones, elixirs y frascos"),
 ["management-auction"]=page("esMX","management-auction","Controles de la subasta"),
 ["management-ledger"]=page("esMX","management-ledger","Carga, bolsas y entrega"),
 ["management-queries"]=page("esMX","management-queries","Whispers y enlaces bancarios"),
 ["management-finance"]=page("esMX","management-finance","Mantenimiento y recuperación"),
 ["management-test"]=page("esMX","management-test","Pruebas y acceso rápido"),
 ["management-profiles"]=page("esMX","management-profiles","Matriz de asignación y cola"),
 ["management-sharing"]=page("esMX","management-sharing","Exportación, importación y distribución de perfiles"),
 ["management-lootvariants"]=page("esMX","management-lootvariants","Variaciones de elementos y sin disencantador"),
 ["management-navigation"]=page("esMX","management-navigation","Árbol de menú de configuración"),
 ["bidder"]=page("esMX","bidder","Bidder"),
 ["loot-master"]=page("esMX","loot-master","Maestro de asignación"),
 ["localization"]=page("esMX","localization","Idiomas y guía de la CE"),
}
L.guide.locales["ruRU"]={
 ["installation"]=page("ruRU","installation","Установка и обновления"),
 ["management-roles"]=page("ruRU","management-roles","Роли и начало"),
 ["management-rewards"]=page("ruRU","management-rewards","Матрица рейда и успех"),
 ["management-consumables"]=page("ruRU","management-consumables","Позиции, эликсиры и колбы"),
 ["management-auction"]=page("ruRU","management-auction","Аукционный контроль"),
 ["management-ledger"]=page("ruRU","management-ledger","Лут, сумки и доставка"),
 ["management-queries"]=page("ruRU","management-queries","Шепоты и банковские ссылки"),
 ["management-finance"]=page("ruRU","management-finance","Обслуживание и восстановление"),
 ["management-test"]=page("ruRU","management-test","Тестирование и быстрый доступ"),
 ["management-profiles"]=page("ruRU","management-profiles","Матрицы лута и очереди"),
 ["management-sharing"]=page("ruRU","management-sharing","Экспорт, импорт и совместное использование профилей"),
 ["management-lootvariants"]=page("ruRU","management-lootvariants","Варианты пунктов и никакого разочарования"),
 ["management-navigation"]=page("ruRU","management-navigation","Дерево меню конфигурации"),
 ["bidder"]=page("ruRU","bidder","участник торгов"),
 ["loot-master"]=page("ruRU","loot-master","Мастер лута"),
 ["localization"]=page("ruRU","localization","Языки и руководство ЕС"),
}
L.guide.locales["koKR"]={
 ["installation"]=page("koKR","installation","설치 및 업데이트"),
 ["management-roles"]=page("koKR","management-roles","역할 및 시작"),
 ["management-rewards"]=page("koKR","management-rewards","레이드 매트릭스 및 성공"),
 ["management-consumables"]=page("koKR","management-consumables","Potions, elixirs 및 플라스크"),
 ["management-auction"]=page("koKR","management-auction","Auction 통제"),
 ["management-ledger"]=page("koKR","management-ledger","Loot, 부대 및 납품"),
 ["management-queries"]=page("koKR","management-queries","Whispers 및 은행 링크"),
 ["management-finance"]=page("koKR","management-finance","유지 보수 및 복구"),
 ["management-test"]=page("koKR","management-test","테스트 및 빠른 접근"),
 ["management-profiles"]=page("koKR","management-profiles","Loot 매트릭스 및 큐"),
 ["management-sharing"]=page("koKR","management-sharing","프로필 수출, 수입 및 공유"),
 ["management-lootvariants"]=page("koKR","management-lootvariants","품목 변종 및 disenchanter 없음"),
 ["management-navigation"]=page("koKR","management-navigation","구성 메뉴 트리"),
 ["bidder"]=page("koKR","bidder","뚱 베어"),
 ["loot-master"]=page("koKR","loot-master","Loot 마스터"),
 ["localization"]=page("koKR","localization","언어 및 EC 가이드"),
}
L.guide.locales["zhCN"]={
 ["installation"]=page("zhCN","installation","安装和更新"),
 ["management-roles"]=page("zhCN","management-roles","角色和开始"),
 ["management-rewards"]=page("zhCN","management-rewards","突袭矩阵和成功"),
 ["management-consumables"]=page("zhCN","management-consumables","药剂、灵药和花瓶"),
 ["management-auction"]=page("zhCN","management-auction","拍卖控制"),
 ["management-ledger"]=page("zhCN","management-ledger","抢劫、行李和交货"),
 ["management-queries"]=page("zhCN","management-queries","耳语和银行链接"),
 ["management-finance"]=page("zhCN","management-finance","维修和回收"),
 ["management-test"]=page("zhCN","management-test","测试和快速接入"),
 ["management-profiles"]=page("zhCN","management-profiles","巢穴矩阵和队列"),
 ["management-sharing"]=page("zhCN","management-sharing","配置导出、导入和共享"),
 ["management-lootvariants"]=page("zhCN","management-lootvariants","物品变体和无迷幻剂"),
 ["management-navigation"]=page("zhCN","management-navigation","配置菜单树"),
 ["bidder"]=page("zhCN","bidder","投标人"),
 ["loot-master"]=page("zhCN","loot-master","抢劫主人"),
 ["localization"]=page("zhCN","localization","语文和欧共体指南"),
}
L.guide.locales["zhTW"]={
 ["installation"]=page("zhTW","installation","安裝和更新"),
 ["management-roles"]=page("zhTW","management-roles","角色和開始"),
 ["management-rewards"]=page("zhTW","management-rewards","突襲矩陣和成功"),
 ["management-consumables"]=page("zhTW","management-consumables","藥劑、靈藥和花瓶"),
 ["management-auction"]=page("zhTW","management-auction","拍賣控制"),
 ["management-ledger"]=page("zhTW","management-ledger","搶劫、行李和交貨"),
 ["management-queries"]=page("zhTW","management-queries","耳語和銀行連結"),
 ["management-finance"]=page("zhTW","management-finance","維修和回收"),
 ["management-test"]=page("zhTW","management-test","測試和快速接入"),
 ["management-profiles"]=page("zhTW","management-profiles","巢穴矩陣和佇列"),
 ["management-sharing"]=page("zhTW","management-sharing","配置匯出、匯入和共享"),
 ["management-lootvariants"]=page("zhTW","management-lootvariants","物品變體和無迷幻劑"),
 ["management-navigation"]=page("zhTW","management-navigation","配置選單樹"),
 ["bidder"]=page("zhTW","bidder","投標人"),
 ["loot-master"]=page("zhTW","loot-master","搶劫主人"),
 ["localization"]=page("zhTW","localization","語文和歐共體指南"),
}
