import type { Manual } from "@/content/manual/types";

// Las tres capturas de los pasos de la página de la demo se reutilizan.
const STEP: Record<string, number> = { window: 1, gantt: 2, "gantt-scurve": 3 };
const shot = (name: string) =>
  STEP[name] ? `/demos/en/cpp_budget-${STEP[name]}.jpg` : `/demos/en/cpp_budget-m-${name}.jpg`;

/** Full manual of Construction Budgets (C++), in English. Same chapters, in the same order, as cpp_budget-es.ts. */
export const budgetEn: Manual = {
  ui: {
    title: "Construction Budgets",
    subtitle:
      "Full manual: budget, measurements, the plan (CAD) with walls, doors and windows, resources, price database, construction scheduling, tracking, certification, AI assistant and its API for Claude or ChatGPT, documents (Excel, images and PDF) and license, with BC3, BIM30 Excel, Template 2000 and the .b30 file",
    intro:
      "How to use the construction budget app made with DMarlon Studio in C++: every ribbon tab, every panel and every file format, with examples on the sample project.",
    contents: "Contents",
    chapter: "Chapter",
    previous: "Previous",
    next: "Next",
    onThisPage: "On this page",
    downloadPdf: "Download the manual as PDF",
    allChapters: "All chapters",
    version: "Version",
    printTitle: "Application manual",
  },
  chapters: [
    // ------------------------------------------------------------------ 1
    {
      slug: "introduction",
      title: "Introduction",
      summary: "What the app is, what its window looks like and how to start with the sample project.",
      sections: [
        {
          id: "what",
          title: "What it is",
          blocks: [
            {
              type: "p",
              text: "**Construction Budgets** is a desktop application for macOS and Windows, written in C++ with FLTK, that takes the budget of a construction project from start to finish: chapters, items and their resources (materials, labor, equipment and subcontracts), measurements with BIM links, a CAD with the project's plan (walls, doors and windows) that the measurements come from, margins and sale price, a price bank, construction scheduling with a Gantt chart and tracking with a baseline, a status date and earned value.",
            },
            {
              type: "p",
              text: "The project is saved in a single **BIM30** file (`.b30`, a SQLite database inside) that can be shared, and it is imported and exported as **BC3** (FIEBDC-3), **BIM30 Excel**, **Template 2000** and **schedule XML**. Everything works in Spanish and English, in light or dark mode.",
            },
            {
              type: "img",
              src: shot("window"),
              alt: "The Construction Budgets window with the sample project",
              caption: "The main window: the ribbon on top, the tree on the left, the item table in the middle, the BIM viewer on the right and the measurements below.",
            },
          ],
        },
        {
          id: "window",
          title: "The window",
          blocks: [
            {
              type: "table",
              head: ["Part", "What it is for"],
              rows: [
                ["**Ribbon**", "Right below the menu: the **Home**, **Construction Budget**, **Measurements**, **Resources & prices**, **Scheduling**, **Reports** and **View** tabs, with their buttons in groups, and on the right the padlock (lock with a PIN) and the user's initials. The project name is in the window title."],
                ["**Budget tabs**", "Each open budget in its own tab; the **+** opens a new one. A dot (•) marks unsaved changes."],
                ["**Budget tree (WBS)**", "Chapters, items and resources with their amount; **+** opens and **−** closes. At the top, a filter to find chapters and items by code or name (⌘F / Ctrl+F); the buttons expand, collapse or fold the panel. **Right-clicking** a node opens its menu (see below)."],
                ["**Budget and items**", "The lines of the chosen chapter or item: concept, code, name, unit, quantity, cost, amount, margin, price and sale amount."],
                ["**BIM viewer**", "The building with the IFC elements linked to the item highlighted, and the **Costs** tab with the breakdown."],
                ["**Bottom panel**", "**Measurements**, **Breakdown**, **BIM properties** and **Text** of the chosen item."],
                ["**Status bar**", "Cost, sale and margin of the whole project, and the last message."],
              ],
            },
            {
              type: "p",
              text: "The panels fold to the edges with the button in their corner and grow by dragging the divider, which leaves more room for the table on small screens.",
            },
            {
              type: "img",
              src: shot("folded"),
              alt: "The side panels folded to the edges",
              caption: "With the tree and the BIM viewer folded, the table takes the whole width.",
            },
          ],
        },
        {
          id: "tree-menu",
          title: "The tree menu (right-click)",
          blocks: [
            {
              type: "p",
              text: "**Right-clicking** a chapter, an item or a resource in the tree opens its menu, which works on that node without having to find it in the table first:",
            },
            {
              type: "table",
              head: ["Command", "What it does"],
              rows: [
                ["**Open**", "Goes into the chapter or the item (its breakdown in the table)."],
                ["**New subchapter inside** / **New item inside**", "On a chapter, adds a subchapter or an item at its end. On the project root: **New chapter** and **New item**."],
                ["**New chapter at the same level** / **New item at the same level**", "Adds a new one right after the one clicked, in the same chapter."],
                ["**Copy**, **Cut** and **Paste**", "Copy or cut the node with everything inside; **Paste inside** (on a chapter) puts it at its end and **Paste** (on an item), after it."],
                ["**Duplicate**, **Move up** and **Move down**", "A copy with another code, or one place up or down in its chapter."],
                ["**Delete**", "Removes it (asks for confirmation)."],
                ["**Expand everything inside** / **Collapse**", "Opens the chapter with all its subchapters, or closes it."],
              ],
            },
            {
              type: "note",
              text: "Everything in the menu can be undone with ⌘Z / Ctrl+Z, as from the ribbon.",
            },
          ],
        },
        {
          id: "start",
          title: "First steps",
          blocks: [
            {
              type: "ol",
              items: [
                "Open the app. With no budget open you see the **start screen**: **New budget**, **Open budget** (.b30, BC3 or Excel), **Open the sample** or **Open a document** (Excel, Word, PowerPoint, PDF or an image). The sample is the **Las Acacias building**, a building with 12 homes, five chapters, measurements, BIM links and a construction schedule that is already being tracked.",
                "Click a chapter in the tree: the table shows its lines. Double-click an item to go into it and see its breakdown.",
                "Change a quantity or a price by typing in the table: everything is recalculated at once, up to the project total.",
                "Save with **Home › Save** (⌘S / Ctrl+S): the project goes into a `.b30` file.",
              ],
            },
            {
              type: "note",
              text: "Every change can be undone with **Undo** (⌘Z / Ctrl+Z) and redone with **Redo** (⇧⌘Z / Ctrl+Y).",
            },
            {
              type: "img",
              src: shot("start"),
              alt: "The start screen with no budget open",
              caption: "With no budget open: create one, open a saved one, the sample or a document.",
            },
            {
              type: "p",
              text: "The app does not create budgets on its own: when it opens there is none and, when you close the tab of the last one, the start screen comes back. Meanwhile the ribbon only lets you create or open; workbooks and documents can still be opened and edited, although they cannot be linked to an item until there is a budget.",
            },
            {
              type: "p",
              text: "**New** (on the ribbon, in **File**, with the tabs' **+** or with ⌘N / Ctrl+N) asks what to create: a **Budget**, a Word **Document**, a **Spreadsheet**, a **PDF** with one blank A4 page, an **Image** (a white 1280 × 720 canvas) or a **Presentation** with its title slide. Each one opens in its own tab, with its ribbon, and asks where to go when you save it. Esc or **Cancel** create nothing. The start screen's **New budget** card creates the project without asking.",
            },
            {
              type: "img",
              src: shot("new"),
              alt: "The New dialog with the six things you can create",
              caption: "New: budget, document, spreadsheet, PDF, image or presentation.",
            },
          ],
        },
      ],
    },
    // ------------------------------------------------------------------ 2
    {
      slug: "budget",
      title: "The budget",
      summary: "Chapters, items and resources: create, reorder, go into an item and work out prices.",
      sections: [
        {
          id: "structure",
          title: "Chapters, items and resources",
          blocks: [
            {
              type: "p",
              text: "A budget is a tree. The **project** contains **chapters**; a chapter contains subchapters and **items**; an item breaks down into **resources** with their yield (quantity per unit of item). The icon of each line tells what it is:",
            },
            {
              type: "table",
              head: ["Icon", "Nature", "What it is"],
              rows: [
                ["Four green squares", "**Chapter**", "Groups items and subchapters; its amount is the sum of what it contains."],
                ["Yellow list", "**Item**", "A unit of work with its unit (m², m³, ud…), its measured quantity and its price."],
                ["Brown “m”", "**Material**", "A material with its price per unit."],
                ["Orange person", "**Labor**", "Hours of a trade (skilled worker, laborer…)."],
                ["Teal gear", "**Equipment**", "Machinery by the hour or by the day."],
                ["Purple “S”", "**Subcontract**", "Work contracted to another company."],
                ["“%”", "**Auxiliary means**", "A percentage of the sum of the previous lines of the item."],
              ],
            },
            {
              type: "p",
              text: "In the table, the **Concept** column shows the nature with a colored label, so each line is recognized at a glance.",
            },
          ],
        },
        {
          id: "create",
          title: "Create and reorder",
          blocks: [
            {
              type: "p",
              text: "In the **Construction Budget** tab of the ribbon:",
            },
            {
              type: "table",
              head: ["Button", "What it does"],
              rows: [
                ["**New chapter** / **Subchapter**", "Adds a chapter at the level of the chosen one or one inside it."],
                ["**New item**", "Adds an item to the chapter, with the name ready to type."],
                ["**Duplicate**", "Copies the line with another code (⌘D / Ctrl+D)."],
                ["**Copy** / **Paste**", "Copies lines and pastes them into this budget or another one (chapter 5)."],
                ["**Delete**", "Removes the ticked lines (it asks first)."],
                ["**Move up** / **Move down**", "Changes the order inside the chapter."],
                ["**Recalculate**", "Works out every price again from the resources."],
                ["**Margin and prices**", "Opens the project data with the margins (chapter 4)."],
              ],
            },
            {
              type: "p",
              text: "Tick several lines with the box on the left to delete, copy or move them together. The code, name, unit, quantity and price are typed directly in the table: double-click the cell, press **Enter** or **F2**, or just start typing. The cell opens in white with what you type and a colored border; **Enter** keeps it, **Tab** moves to the next cell, **↑** and **↓** to the row above or below and **Esc** leaves it as it was. In the tree, **+** opens a chapter or an item and **−** closes it.",
            },
          ],
        },
        {
          id: "inside",
          title: "Go into an item",
          blocks: [
            {
              type: "p",
              text: "**Double-click** an item (or a chapter) to go into it: the table shows its breakdown and the title shows the path (project › chapter › item). The arrow in the title, or **Alt+↑**, goes up a level. The tree opens the item and marks the chosen line.",
            },
            {
              type: "img",
              src: shot("inside"),
              alt: "Inside an item: its breakdown in the table",
              caption: "Inside the item: the same columns as in a chapter, and its quantity below in the panel header.",
            },
            {
              type: "p",
              text: "The item **quantity** is shown and changed below, in the header of the **Measurement / Quantity breakdown** panel, to the right of the title: the code, the name and the quantity with its price and amount (quantity × price). It applies to the line selected in a chapter and, inside an item, to the item itself. Type it and press **Enter** (or move on); **Esc** brings back the previous one and ⌘/Ctrl + Z undoes it. If the item has measurements, the quantity comes from them and is not typed by hand: the **See the measurements** link opens their tab.",
            },
            {
              type: "p",
              text: "The price of the item is the sum of its resources: **yield × price** for each one, plus the percentages of the previous lines. If an item has no breakdown, its price is typed by hand. The table always has the same columns as in a chapter, with the same titles: **Quantity** holds how much of each resource goes into one unit of the item (its yield, also shown below in **Breakdown**), and the item **Margin** with the **Price** and **Sale amount** of each resource; the sale total is the sale price of the item in its chapter.",
            },
          ],
        },
        {
          id: "breakdown",
          title: "The breakdown in the bottom panel",
          blocks: [
            {
              type: "p",
              text: "Without going into the item, the **Breakdown** tab of the bottom panel shows its resources with the type, yield, price, amount and **% of cost** of each one.",
            },
            {
              type: "img",
              src: shot("decomposition"),
              alt: "The Breakdown tab of the bottom panel",
              caption: "The breakdown of the chosen item, without leaving the chapter.",
            },
          ],
        },
        {
          id: "prices",
          title: "Cost, margin and sale",
          blocks: [
            {
              type: "p",
              text: "Each line has its **cost** (what it takes to build it) and its **margin**: the sale **price** is the cost plus the margin, and the **sale amount** is the price times the quantity. An item without its own margin uses the project's. Totals are rounded as in the source document.",
            },
            {
              type: "code",
              code: "Amount      = Quantity × Cost\nSale price  = Cost × (1 + Margin)\nSale amount = Quantity × Sale price",
            },
          ],
        },
      ],
    },
    // ------------------------------------------------------------------ 3
    {
      slug: "measurements",
      title: "Measurements and BIM",
      summary: "Measurement lines with units, length, width, height and formulas, and their link to the IFC model.",
      sections: [
        {
          id: "lines",
          title: "Measurement lines",
          blocks: [
            {
              type: "p",
              text: "Choose an item and open the **Measurements** tab of the bottom panel. Each line has a space or description, **Units (N)**, **Length (X)**, **Width (Y)**, **Height (Z)**, an optional **Formula** and its **Partial**. The sum of the partials is the quantity of the item.",
            },
            {
              type: "p",
              text: "In the **Measurements** tab of the ribbon: **Add line**, **Subtotal** (partial or running) and **Delete line**.",
            },
            {
              type: "note",
              text: "In the formula, `a`, `b`, `c` and `d` are the units, length, width and height. For example `a*b*c*0.5` for half a volume, or `(b+c)*2*d` for the perimeter times the height. `+ - * / ^` and brackets are allowed.",
            },
          ],
        },
        {
          id: "bim",
          title: "BIM links",
          blocks: [
            {
              type: "p",
              text: "The **BIM link** column of each measurement line keeps the IFC identifier of the measured element. The **BIM viewer** on the right highlights the linked elements of the chosen item (in the project's plan, if it has one; otherwise in the building outline), and the **BIM properties** tab shows its code, nature, unit, identifiers, linked elements, margin, unit cost and where it is used.",
            },
          ],
        },
      ],
    },
    // ------------------------------------------------------------------ 3b
    {
      slug: "plan",
      title: "The plan (CAD)",
      summary: "A CAD inside the project: what it is for, 2D drawing and editing, walls, doors and windows, the 3D view, materials and AI render, layers, DXF, DWG and JSON, and objects that measure the items, with a step-by-step example.",
      sections: [
        {
          id: "plan-what",
          title: "What it is and what it is for",
          blocks: [
            {
              type: "p",
              text: "A budget is measured on the drawings: metres of partition, square metres of facade, cubic metres of footings, how many doors. The usual way is to measure in a CAD program and copy the numbers by hand, and when the drawing changes you measure again. In this app the **plan is inside the project** and the measurements **come from it**: each measurement line can be linked to objects on the plan and updates by itself when those objects change.",
            },
            {
              type: "p",
              text: "The CAD is based on the one in **ERPSqlite** and works like the usual CAD programs: command line, object snap, ORTHO, grid and layers. It also draws with **building elements** (walls with thickness and height, doors and windows), opens and saves **DXF**, opens **DWG**, and reads and writes **JSON**, the format an AI can also draw with.",
            },
            {
              type: "ol",
              items: ["**Get the plan**: open it (DXF, DWG or JSON), draw it on the **Plan** and **Architecture** tabs, or press **Open the sample**.", "**Choose the item** in the tree: its objects are highlighted on the plan.", "**Choose the objects** that measure it and press **Link to item**: a measurement line is added with their length, area, volume or count, depending on the item's unit.", "**Change the plan** whenever needed: the item's measurement and amount update by themselves, and come back with undo."],
            },
            {
              type: "note",
              text: "Plans are saved inside the project's `.b30` file: there is no need to keep the DXF files separately. The **BIM viewer** on the right of the budget is this same plan.",
            },
          ],
        },
        {
          id: "plan-tab",
          title: "The Plan tab",
          blocks: [
            {
              type: "p",
              text: "The project keeps its **plans** inside, in the same `.b30` file, with undo like everything else. The **Plan** ribbon tab opens them: the tree of chapters and items stays on the left, the plan in the middle, the **command line** below and, on the right, the **project plans**, their **layers**, the **selection** and **the item**.",
            },
            {
              type: "img",
              src: shot("cad"),
              alt: "The Plan tab with the sample floor, the item's facade highlighted and the layers panel",
              caption: "The sample floor: picking the facade item in the tree highlights its objects in the plan.",
            },
            {
              type: "p",
              text: "When you pick an item in the tree, its objects are **highlighted** (those of its BIM elements and those linked to its measurements). **Open the sample** brings a typical floor with facades, partitions, footings, slab, lift and dimensions, linked to the budget items.",
            },
            {
              type: "table",
              head: ["Button", "What it does"],
              rows: [
                ["**New plan**", "An empty plan in the project, with the Partitions, Dimensions and Labels layers."],
                ["**Open plan**", "Reads a **DXF**, a **DWG** or a **JSON** file and adds it to the project (with no project open, it creates one)."],
                ["**Export DXF/JSON**", "Saves the plan as DXF (R12, which any CAD program reads) or as JSON."],
                ["**Line**, **Polyline**, **Rectangle**, **Circle**, **Arc**, **Text**, **Dimension**", "The drawing commands."],
                ["**Move**, **Copy**, **Rotate**, **Mirror**, **Offset**, **Erase**", "The editing commands on the selection."],
                ["**Measure** and **Area**", "The distance between two points, or the area and perimeter of an outline."],
                ["**Link to the item**", "The selection measures the item picked in the tree (see below)."],
                ["**Draw with JSON**", "Paste a JSON drawing, the same format an AI writes."],
                ["**3D view** and **Cut at 1.5 m**", "The plan in 3D, whole or cut to see inside (see “The 3D view”)."],
                ["**Material** and **AI render**", "The material of the selection and a photorealistic image of the 3D view (see “Materials and AI render”)."],
                ["**Zoom extents**", "See the whole plan."],
              ],
            },
          ],
        },
        {
          id: "plan-draw",
          title: "Drawing and editing",
          blocks: [
            {
              type: "p",
              text: "As in CAD programs, each command asks for what it needs on the **command line**: answer with a click on the plan or by typing. Just start typing over the plan and the text goes to the command line; **Enter** or **space** sends it, **Esc** cancels and **↑ ↓** bring back earlier ones.",
            },
            {
              type: "table",
              head: ["You type", "Meaning"],
              rows: [
                ["`L`, `PL`, `REC`, `C`, `A`, `T`, `DIM`", "Line, polyline, rectangle, circle, arc, text and dimension (Spanish names work too: `LINEA`, `CIRCULO`, `COTA`…)."],
                ["`M`, `CO`, `RO`, `SC`, `MI`, `O`, `E`", "Move, copy, rotate, scale, mirror, offset and erase (also `MOVE`, `COPY`, `ROTATE`, `SCALE`, `MIRROR`, `OFFSET`, `ERASE`)."],
                ["`12,5`", "The point x = 12, y = 5."],
                ["`@4,3`", "Relative: 4 right and 3 up from the last point."],
                ["`@6<90`", "Polar: 6 away at 90° from the last point."],
                ["`5`", "A distance towards the mouse (or the radius, angle or factor being asked for)."],
                ["`C`", "In a line or polyline, closes the outline."],
                ["`Z`, `U`, `ALL`", "Zoom extents, undo and select all."],
                ["`3D`, `2D`, `CUT`", "The 3D view, back to the plan and cut at 1.5 m."],
                ["`MAT brick`, `MAT -`", "Set or remove the material of the selection."],
              ],
            },
            {
              type: "ul",
              items: [
                "**Selecting**: click an object (with ⇧ to add or remove it); a window from left to right selects what is inside and from right to left what it touches. **Delete** erases the selection.",
                "**Object snap (OSNAP, F3)**: the cursor snaps to endpoints, midpoints, centers, quadrants and intersections.",
                "**ORTHO (F8)** draws only horizontally and vertically; **GRID (F7)** turns the grid on or off.",
                "**Wheel** to zoom where the mouse is; middle button or **space + drag** to pan; **right click** is Enter.",
              ],
            },
            {
              type: "p",
              text: "On the right, **Layers**: clicking a name makes it current (where you draw), the **eye** turns it off or on and the **lock** protects it from changes. Below, **Selection** shows what it is, its layer, its BIM element, its height and what it measures.",
            },
          ],
        },
        {
          id: "plan-architecture",
          title: "Walls, doors and windows",
          blocks: [
            {
              type: "p",
              text: "The **Architecture** ribbon tab draws with building elements: **walls** with a thickness and a height, **rooms** (four walls at once) and the **doors** and **windows** that sit inside the walls. Openings belong to their wall: they move, copy, rotate and undo with it, and they are subtracted when measuring.",
            },
            {
              type: "img",
              src: shot("arch"),
              alt: "The typical floor up close: walls with a thickness, doors with their swing and windows on the facade",
              caption: "The walls of the typical floor, with the flats' doors and the facade windows; on the right, the chosen window and what the facade measures without its openings.",
            },
            {
              type: "table",
              head: ["Command", "What it does"],
              rows: [
                ["**Wall** (`W`, `WALL`)", "Mark the points of the **axis**; `C` closes and **Enter** ends. Before the first point, a number changes the **thickness** (0.20 m to start with) and `H` followed by a number, the **height** (2.70 m). Corners are mitred."],
                ["**Room** (`ROOM`)", "Two corners (or `@width,depth`) give the four walls, closed, with the thickness and height of the Wall command."],
                ["**Door** (`DO`, `DOOR`)", "Click on a wall, on the side it should open to: the door is centred there, with its leaf and swing. A number first changes the **width** (0.825 m; from 1.30 m it has two leaves)."],
                ["**Window** (`WI`, `WINDOW`)", "Click on a wall: a 1.20 × 1.20 m window with a 0.90 m sill. A number first changes the width."],
                ["**Flip the opening** (`F`)", "With a door chosen, it opens to the other side, then the hinge changes side."],
                ["**Erase** (Delete)", "Clicking on a door or window chooses only the opening: Erase removes it and keeps the wall."],
              ],
            },
            {
              type: "p",
              text: "If the opening does not fit (the segment is shorter or it overlaps another opening), the app says so and leaves it out. With a wall chosen, **Selection** shows its thickness, its height and how many doors and windows it has; if you clicked on an opening, its size too.",
            },
          ],
        },
        {
          id: "plano-estructura",
          title: "Structural analysis: loads, axial, shear and bending",
          blocks: [
            {
              type: "p",
              text: "The **Structure** tab analyses plane frames and trusses with the stiffness method, like ERPSqlite's structures module: draw the **bars** on the plan, add **supports**, **hinges** and **loads**, and **Analyse** gives the **axial forces** (N), **shear** (V), **bending moments** (M), the **deflected shape** and the **reactions**, with a check of the steel bars.",
            },
            {
              type: "img",
              src: shot("cad-struct"),
              alt: "The typical frame of a shed with a Pratt truss, analysed: diagonals in tension in red, verticals and top chord in compression in blue",
              caption: "A shed frame with a Pratt truss: 6 kN/m on the roof and 2 kN/m of wind on the column. Axial forces: tension in red (the diagonals and the bottom chord), compression in blue (verticals, top chord and columns).",
            },
            {
              type: "table",
              head: ["Button (command)", "What it does"],
              rows: [
                ["**Bar** (`BAR IPE200`)", "Asks for the **section** and starts drawing lines on its layer, `EST IPE200`. Any line or polyline on an `EST …` layer is a bar: steel profiles (`IPE`, `HEB`, `UPN`, `SHS100x5`, `RHS120x80x5`, `CHS114x5`, `L60x6`, `2L80x8`) or b × h sections in cm (`EST 30x50`). A leading number puts several equal profiles together, spaced and joined with batten plates, like the chords of a panel bridge: `EST 4UPN100` is four UPN 100, which buckle about each one's strong axis. Bars are split where they meet or cross."],
                ["**Modulus E** (`EMOD 30`)", "The elastic modulus, in GPa, of the b × h sections (concrete or timber); profiles use steel's, 210 GPa."],
                ["**Fixed**, **Pinned**, **Roller** (`FIXED`, `PIN`, `ROLLX`, `ROLLY`)", "A support at the node you click: it stops both movements and the rotation, both movements, or only the vertical one (`ROLLY`, only the horizontal one)."],
                ["**Hinge** (`HINGE`)", "Releases the rotation of every bar at that node: in a truss, put one at every node."],
                ["**Point load** (`LOAD 10 down`)", "kN at a node or on a bar, down, up, left or right; with `cw` or `ccw`, a moment in kN·m."],
                ["**Line load** (`DLOAD 5 down`, `DLOAD 0 8 down`)", "kN/m between two points of a bar (or of several in line): uniform or, with two values, triangular or trapezoidal."],
                ["**Delete** (`STDEL`)", "Removes the support, hinge or load nearest to the click."],
                ["**Analyse** (`CALC`)", "Solves the structure and says in the status bar whether it is **statically determinate**, **indeterminate** (and its degree) or **unstable**, with the maximum axial force, shear and moment and the steel utilisation."],
                ["**Axial**, **Shear**, **Bending**, **Deflection**, **Reactions** (`DIAG N`, `V`, `M`, `D`, `R`)", "The diagram shown on the plan; the same button again hides it (`DIAG 0`). It is redone by itself when a bar, support or load changes."],
              ],
            },
            {
              type: "img",
              src: shot("cad-struct-m"),
              alt: "The bending moments of the same frame: parabolas in the top chord between nodes and the moment of the columns from the wind",
              caption: "Bending moments, drawn on the tension side: the top chord bends between nodes under the line load, and the columns under the wind.",
            },
            {
              type: "ul",
              items: [
                "Constant axial forces (the bars of a truss) show as a band of the bar's colour with its value; varying ones, shear and bending as a hatched diagram with its maximum. Labels never overlap: loads close together are staggered and, when two diagram values land in the same place, the larger one stays (every value is in the analysis result).",
                "**The steel check** (S275, γM = 1.05) adds tension or buckling (curve b, with the bar's length between nodes) and bending: above 100 % the bar fails. b × h sections are analysed but not checked.",
                "Supports, hinges and loads are saved with the plan and undone like the drawing. If something lies off the bars, the analysis warns.",
                "Through the **API**, `PUT /plans/{n}/structure` sets the supports and loads, `GET /plans/{n}/analyze` returns the result bar by bar and `POST /plans/{n}/analyze` with `draw` writes the diagrams as layers (or into a new plan) to print them with **PDF sheets**.",
              ],
            },
            {
              type: "note",
              text: "It is a first-order elastic analysis in the plane, meant for preliminary sizing and for the report; a structural design is signed by an engineer with their own analysis and the code's load combinations.",
            },
          ],
        },
        {
          id: "plano-tierras",
          title: "Earthworks: ground, pads, cut and fill",
          blocks: [
            {
              type: "p",
              text: "The **Earthworks** tab calculates the earthworks of a site, like ERPSqlite's module: you give the **ground points** (X, Y and level), the app **triangulates** them and, with a **grade** or some **pads** at their level, works out the **cut** and the **fill** with their **slopes**, the **swell** of the surplus and the **affected area**. The budget items are measured from the terrain: if a pad changes, they update by themselves.",
            },
            {
              type: "img",
              src: shot("cad-earth"),
              alt: "A site with two pads and a pond: cut in oranges and fill in greens, with the ground and design contours",
              caption: "Cut (oranges) and fill (greens) by depth, with the slopes around each pad; in brown, the ground contours, and in red, those of the finished ground. The status bar gives the volumes.",
            },
            {
              type: "table",
              head: ["Button (command)", "What it does"],
              rows: [
                ["**Point** (`EPOINT`)", "One ground point per click, at the level you type (the last one repeats)."],
                ["**Import points**", "A CSV, TXT or XYZ from the total station or the GPS: each line `name; X; Y; Z; design Z` or `X Y Z`. They can be pasted too."],
                ["**Sample** (`EARTHSAMPLE`)", "ERPSqlite's sample terrain, to try it out."],
                ["**Grade** (`GRADE 101.5`)", "The design level of every point without its own (`GRADE -` removes it)."],
                ["**Pad** (`PAD 104.5`)", "A level platform: a closed polyline on the `PLATFORMS` layer. With polylines picked, it converts them; otherwise you draw it."],
                ["**Slopes** (`SLOPES 1 1.5`)", "The cut and fill slopes, horizontal per 1 vertical: from the edge of each pad down or up to the ground."],
                ["**Swell** (`SWELL 1.25`)", "The surplus is hauled swollen: 1.25 is 25 % more once loaded."],
                ["**Calculate** (`EARTH`)", "Points, triangles, cut, fill, surplus or shortfall and the affected area, in the status bar."],
                ["**Cut and fill**, **Contour lines**, **Show points**", "What you see on the plan: the zones by depth, the contours (ground and design; `CONTOURS 0.5` changes the interval) and the points with their name and level."],
                ["**Section** (`PROFILE`)", "With a line or polyline picked, it draws the ground and design profile on a new plan, with the cut and fill hatching and the table of distances, levels and differences."],
                ["**Create items**", "A chapter with clearing, excavation, embankment and haulage to the tip (or borrow), each one measured from the terrain."],
              ],
            },
            {
              type: "img",
              src: shot("cad-earth-pts"),
              alt: "The survey points with their name and level, and the ground contours",
              caption: "Show points: each survey point with its name and level, over the contour lines.",
            },
            {
              type: "ul",
              items: [
                "**The calculation**: the ground is triangulated (Delaunay) and the design is evaluated on a fine grid; in each triangle, the volume is split along the line where the design meets the ground. Each pad gives its own cut and fill with its slopes.",
                "**Measuring from the terrain**: when an item is linked to the plan, the `cut`, `fill`, `haul`, `borrow` and `earth-area` measures take the whole terrain or only the picked pads.",
                "**On the sheets**: cut and fill come out with their legend by depth and the volumes, between the scale bar and the title block.",
                "Through the **API**, `PUT /plans/{n}/earth` sets the points, grade, slopes and pads; `GET /plans/{n}/earth` returns the volumes (per pad too); `POST /plans/{n}/earth/section` draws sections (in `columns` columns) and `POST /plans/{n}/earth/items` creates the items.",
              ],
            },
            {
              type: "note",
              text: "It is a design calculation on the point grid you give: the denser the survey, the closer it gets. The job is settled with the sections measured on site.",
            },
          ],
        },
        {
          id: "plan-road",
          title: "Roads: centre line, grade line, sections and mass haul",
          blocks: [
            {
              type: "p",
              text: "On the **Earthworks** tab, a **road** is a **centre line** (a line, polyline or arc on the `AXIS` layer) with its **typical section** (the formation width and the crossfall) and its **grade line**: the vertices with their chainage, level and vertical curve length. The app works it out over the ground every so many metres (the **step**): at each section, the grade level on the centre line, the formation with its crossfall, the cut and fill **slopes** down to the ground and the **areas**; between sections, the **volumes** by average end areas, and along the centre line, the **mass haul diagram**.",
            },
            {
              type: "img",
              src: shot("cad-road"),
              alt: "A 1.2 km road over the contours: the formation in grey, the slopes by height and the chainages along the centre line",
              caption: "The road in plan: the formation in grey, the slopes coloured by height (oranges in cut, greens in fill) and the chainages along the centre line. The status bar gives the cut and fill.",
            },
            {
              type: "table",
              head: ["Data", "What it is"],
              rows: [
                ["**Centre line**", "The road's line. Through the API it is given by its `axis` (the object's id) or by its points (`axis_points`), and then the app draws it on the `AXIS` layer."],
                ["**Width** and **crossfall**", "The total formation width (carriageway, shoulders and verges) and its fall each side of the centre line, in %."],
                ["**Step** and **start**", "How many metres between sections, and the chainage at the start of the centre line."],
                ["**Grade line vertices**", "`[chainage, level, curve]`: straight grades between vertices and parabolic vertical curves of the given length. The grades and curves appear on the long profile."],
              ],
            },
            {
              type: "ul",
              items: [
                "**In plan**: the formation in grey, the slopes by height, the toe of the slopes in brown and the chainages every 100 m (every 500 m if the centre line is over 20 km), labelled every 500 m. In the **3D view**, the road cuts into the ground.",
                "**The long profile**: the ground, the grade line, the vertices with their chainage, level and curve, the grades in % and the table of chainages, levels and differences, at the vertical exaggeration you ask for (×20, for instance).",
                "**The cross sections**, every so many metres or at the given chainages: the formation, the slopes, the cut and fill hatching, their areas and the table of offsets and levels.",
                "**Measuring**: an item linked to the centre line measures the road's cut, fill and affected area, like a pad.",
                "**Sheets by stretch**: a **window** (`{\"op\":\"window\",\"box\":[x0,y0,x1,y1]}` in the drawing JSON) clips the sheet to a stretch of the route; scales go up to 1:50,000.",
                "Through the **API**, `PUT /plans/{n}/earth` with `roads` sets the roads; `GET /plans/{n}/earth/road?axis=&every=` gives the table of sections (chainage, ground, grade line, difference, areas, where the slopes meet the ground, cumulative volumes and mass haul), and `POST /plans/{n}/earth/section` with `road` draws the long profile (`profile: true`) or the cross sections (`every` or `stations`). For an AI, the `get_road` MCP tool.",
              ],
            },
            {
              type: "note",
              text: "It is a design calculation with a symmetrical typical section, without superelevation or widening; ditches, pavement and culverts are measured in their own items. The job is settled with the sections measured on site. bim30.com has a 10 km road made entirely through the API.",
            },
          ],
        },
        {
          id: "plan-stl",
          title: "STL parts: import, draw their views and export",
          blocks: [
            {
              type: "p",
              text: "**Import STL** (on the **Plan** tab) brings in a 3D model in **STL**, text or binary, the format every CAD program writes and every 3D printer reads. The part comes in as a **mesh**: a plan object with its triangles. In the **top view** it is the part itself: it shows in the **3D view** at its level and it can be measured (volume and surface). The **front**, **side** and **isometric** views draw it with **hidden edges removed**, as lines, for the sheets. **Export STL** does the opposite: it writes the selection (or the whole plan) as binary STL, in millimeters.",
            },
            {
              type: "img",
              src: shot("cad-stl"),
              alt: "An STL part in four views: top, front, side and isometric, with the mesh panel",
              caption: "A bracket imported in top, front, side and isometric views, on a plan in millimeters. The panel gives the view, the triangles, the size and the volume of the selected mesh.",
            },
            {
              type: "table",
              head: ["Field", "What it is"],
              rows: [
                ["**View**", "Top (and 3D), front, side or isometric. Only the top view goes to the 3D view; the other views are drawing, though they keep the part and measure too."],
                ["**Triangles**", "The mesh's triangles, as they come in the STL (up to 2 million)."],
                ["**Size**", "Length × width × height of the part, in the plan's units."],
                ["**Volume**", "The part's volume if the mesh is closed; if it has holes, the app says **open (no volume)**."],
              ],
            },
            {
              type: "ul",
              items: [
                "**Units**: an STL does not state them; the app reads it in **millimeters**, unless you ask for centimeters, meters, inches or feet. **File → Open** on an `.stl` makes a new plan in millimeters with the part in top view; **Import STL** puts it to the right of what is already there.",
                "**Editing**: move, rotate, scale and mirror work on meshes (mirroring flips the triangles so they keep facing outwards).",
                "**Measuring**: an item linked to a mesh measures its **volume** (m³) or its **surface** (m²), and with a factor, anything else: the kilos of filament of a printed part, for example.",
                "**Sheets**: on plans in millimeters the scales start at 1:1, 1:2 and 1:5, the title block says **Millimeters** and the scale bar is in mm.",
                "**DXF**: the top-view mesh is written as `3DFACE` faces and the other views as lines. **Export STL** also writes walls, slabs and the other objects with height, as the 3D view shows them.",
                "Through the **API**, `GET /plans/{n}/stl` lists the meshes (view, triangles, size, surface and volume); `POST /plans/{n}/stl` imports an STL (`path`, `data` in base64 or `text`) with its `views` (`top`, `front`, `side`, `iso`), `units`, `at`, `gap`, `keep_position`, `layer`, `name` and `color`, and with a new index and `plan_name` it makes the plan; `POST /plans/{n}/stl/export` writes it, and `POST /export` takes `stl`. For an AI, the MCP tools `import_stl` and `export_stl`.",
              ],
            },
            {
              type: "note",
              text: "The visible edges come from the borders, the outline of the part and the creases over 25°; curved faces made of many triangles are drawn smooth. bim30.com has a 3D-printable robot arm made entirely through the API: its parts as STL, nine sheets, the budget with the filament measured from the model, and the schedule.",
            },
          ],
        },
        {
          id: "plan-gis",
          title: "GIS: the plan on a map, with data on each object",
          blocks: [
            {
              type: "p",
              text: "The **GIS** tab puts the plan on the Earth. **Locate** gives the plan's origin (0, 0) a **latitude** and a **longitude** (and a rotation if needed): from then on every point of the plan has its geographic coordinates and a **base map** shows under the drawing. Each object can carry **data**, **key = value** pairs (`element = lamp; power = 150; action = replace`), used to colour, label, measure and export.",
            },
            {
              type: "img",
              src: shot("cad-gis"),
              alt: "A square on OpenStreetMap with its lamps, trees, benches and bins coloured by element",
              caption: "Plaza de Olavide (Madrid) on OpenStreetMap: the points are coloured by element, with a legend and a north arrow. The panel gives the chosen point's latitude, longitude and data.",
            },
            {
              type: "table",
              head: ["Button", "What it does"],
              rows: [
                ["**Locate**", "The latitude and longitude of the plan's origin, and its rotation in degrees (the plan's north against true north). Empty, the plan is no longer located."],
                ["**Base map**", "None, **OpenStreetMap**, **satellite**, **topographic** (OpenTopoMap) or the address of a tile server with `{z}`, `{x}` and `{y}` (also `file://` for tiles on disk)."],
                ["**Opacity**", "How much of the map shows, from 0 to 100 %: lower, the drawing stands out more."],
                ["**Point with data**", "A point where you click; the app then asks for its data."],
                ["**Data**", "The data of the selection, on one line `key = value; key = value`. A key with no value is removed."],
                ["**Color by a field**", "Points and closed areas take the colour of one field: numbers in **5 equal intervals** from light to dark; texts with one colour per value (the 9 most frequent; the rest in grey). The legend sits at the top left."],
                ["**Labels**", "Each object has the value of one field written beside it (its code, for example)."],
                ["**Import GeoJSON or CSV**", "Points, lines and polygons from a GeoJSON, or points from a CSV with latitude and longitude columns (separated by commas, semicolons or tabs), with all their properties as data, on the **GIS** layer. If the plan was not located, it is located at the south-west corner of what was imported."],
                ["**Export GeoJSON**", "The selection (or the whole plan) in latitude and longitude, with its data as properties: it opens in QGIS, geojson.io or any mapping program."],
              ],
            },
            {
              type: "ul",
              items: [
                "**Tiles** are downloaded in the background and kept in the user's cache, so the map shows even without a network later. With the `DMS_GIS_OFFLINE` variable the app downloads nothing; with `DMS_GIS_CACHE`, it keeps the tiles in another folder.",
                "**Measuring by data**: in the API, a measurement from the plan accepts a `data` filter (`{\"action\": \"replace\"}`): the item measures only the objects with that data. So one item counts the lamps being replaced and another the new ones, from the same plan.",
                "**Sheets** carry the map at 90 dpi over the whole drawing area, the fills and points with their colour, the labels, the **legend**, the **north arrow** (rotated if the plan is) and the map's **attribution**. In the PDF the map is compressed and, if several sheets share it, it is stored only once.",
                "**Plan measurements are true**: the app uses a local projection (Mercator scaled at the origin's latitude), so the plan's distances and areas are the real ones on the ground, within millimetres across a neighbourhood and a few centimetres over several kilometres.",
                "Through the **API**, `GET /plans/{n}/gis` gives the location, the map, the data keys and the legend; `PUT /plans/{n}/gis` changes them (`lat`, `lon`, `rotation`, `base`, `opacity`, `color_by`, `label_by`); `POST /plans/{n}/gis/points` adds points (`points` with `lat`, `lon` and `data`), a `geojson` or a `csv`; `GET /plans/{n}/gis/geojson` exports, and `POST /export` accepts `geojson`. For an AI, the `get_gis`, `set_gis` and `add_gis_points` MCP tools.",
              ],
            },
            {
              type: "note",
              text: "OpenStreetMap and OpenTopoMap maps have their own terms of use: the app requests them a few at a time, keeps what it downloads and shows their attribution on screen and on the sheets. On bim30.com there is an example built entirely through the API: the renewal of the street lighting and trees of a Madrid neighbourhood, with its OpenStreetMap streets, eight sheets on the map and the budget measured by data.",
            },
          ],
        },
        {
          id: "plan-3d",
          title: "The 3D view",
          blocks: [
            {
              type: "p",
              text: "**3D view** (on the **Plan** and **Architecture** tabs, or the `3D` command) shows the plan in three dimensions: **walls** with their height and openings (reveals, lintels and sills), **doors** with their leaf, **windows** with their glass, and the other objects with a height (slabs, footings, excavations) at their **elevation**, in their layer's colour or their **material**. What has no height stays as lines on the floor. Curved outlines (a circle, an ellipse, a boat hull drawn as a polyline with many points) look **smooth**: no vertical edge is drawn between two segments that turn only slightly.",
            },
            {
              type: "img",
              src: shot("cad-3d"),
              alt: "The sample typical floor in 3D: the facades with the windows of their four floors on top of the basement excavation",
              caption: "The sample in 3D: the facades with their windows, the slab and, below, the basement excavation and the footings. The selected item's facade is highlighted.",
            },
            {
              type: "table",
              head: ["With the mouse", "What it does"],
              rows: [["Drag", "Orbit around the model."], ["⇧ + drag, the middle button or space + drag", "Pan the view."], ["Wheel", "Zoom in and out."], ["Click", "Select the object (with ⇧, add or remove it): it can be linked to the item as in plan."], ["**Zoom extents** (`Z`)", "See the whole model."]],
            },
            {
              type: "p",
              text: "**Cut at 1.5 m** cuts the building at that height, like a floor plan, to see the rooms, partitions and doors inside; what is cut shows in dark grey. Press it again to see the whole building.",
            },
            {
              type: "img",
              src: shot("cad-3d-cut"),
              alt: "The sample cut at 1.5 m: the flats, the core, the partitions and the doors",
              caption: "Cut at 1.5 m: the four flats, the core and the entrance doors.",
            },
            {
              type: "note",
              text: "The 3D view comes from the same plan: change a wall, a door or a layer in plan and it changes in 3D. To draw, go back to the plan with `2D`, with **3D view** again or with any drawing command.",
            },
            {
              type: "p",
              text: "Each object rises from its **base level** to its **height**, so a house of several floors fits in one plan: each floor's walls and slabs at their level, the piers from the stream bed and the cantilevered terraces. In the render image (the one `POST /api/v1/render` returns too) whatever lies below level 0 is hidden, such as the excavation or the footings; if the plan has **terrain** (**Earthworks** tab), everything is shown and the ground itself hides what is buried, so a stream bed, a pool or a basement on a slope come out. The sample house over the waterfall was made this way.",
            },
          ],
        },
        {
          id: "plan-render",
          title: "Materials and AI render",
          blocks: [
            {
              type: "p",
              text: "Each object can carry a **material**: brick, concrete block, concrete, stone, tile, wood, grass, glass, plaster, roof tile or **metal panel** (sandwich panel or sheeting, in 1 m bands). Select the objects and press **Material** (or type `MAT brick`; `MAT -` removes it). The 3D view shows them with their colour and joints (brick courses, block units, wood boards), and the panel on the right shows the material of the selection. It is saved with the project, can be undone and goes into the JSON (`\"mt\": \"brick\"`).",
            },
            {
              type: "p",
              text: "A **roof** is drawn in plan as a closed polyline (the outline of the eaves) with its **pitch**: select it and type `PITCH 25` (degrees; `PITCH 0` removes it). In the 3D view it rises as a **hipped roof**: on a rectangle, two roof planes and two hips with the ridge along the long side; on another shape, a pyramid. With a negative pitch (`PITCH -6`, `\"pt\": -6`) it is a **gable roof**: the ridge runs the full length of the long side and the ends are vertical gables, as on a shed. With the **tile** material, the courses run parallel to the eaves. Its area is measured in **true magnitude** (the plan area divided by the cosine of the pitch), and the AI render knows they are pitched roofs. In the JSON it is `\"pt\": 25`.",
            },
            {
              type: "img",
              src: shot("cad-mat"),
              alt: "A brick facade selected in the 3D view, with its material on the right",
              caption: "The sample's facades in brick; the partitions in plaster; the core in block and the structure in concrete.",
            },
            {
              type: "p",
              text: "**AI render** turns the 3D view into a **photorealistic image** of the building, with **Google Gemini** or **OpenAI**. Set the view as you want the photo (orbit, zoom), press the button and choose:",
            },
            {
              type: "table",
              head: ["Field", "What it is"],
              rows: [
                ["**Service**", "Google Gemini (model `gemini-2.5-flash-image`) or OpenAI (`gpt-image-2`; if your account lacks it, the earlier ones are tried)."],
                ["**API key**", "That service's key (aistudio.google.com or platform.openai.com). It is stored in the system keychain, one per service; leave it empty if already saved."],
                ["**Model**", "Empty: the usual one. Type another if your account has a newer one."],
                ["**Light**", "Sunny day, sunset, overcast or night with the lights on."],
                ["**Garden**, **car**, **people**", "What is added around."],
                ["**Anything else**", "A free instruction (for example “with a small pool”)."],
              ],
            },
            {
              type: "p",
              text: "The app sends the 3D view at 1536 × 1024 pixels, with nothing highlighted and without what is underground (excavations and footings), together with a description that asks for **the same geometry, the same openings and the same framing** and names each element's material. It takes between half a minute and two minutes; you can keep working meanwhile.",
            },
            {
              type: "img",
              src: shot("cad-render-view"),
              alt: "The 3D view image sent to the render service",
              caption: "What is sent: the building with its materials and windows, against the sky. The service returns it as a photo.",
            },
            {
              type: "p",
              text: "The photo is saved **next to the project** (`<project> - render 1.png`, `render 2`…), added to the **selected item's photos** (or the project's, if none is selected) and opened in its tab, where it can be cropped, annotated or exported. Undo removes it from the photos.",
            },
            {
              type: "note",
              text: "The render is made by the chosen service with your key: each image is charged to your account with that service. The 3D view and its description only leave the computer when you press **AI render**.",
            },
          ],
        },
        {
          id: "plan-measure",
          title: "Measuring the items from the plan",
          blocks: [
            {
              type: "p",
              text: "Pick the item in the tree, the objects in the plan and press **Link to the item**: a **measurement line** is added with what they measure, by the item's unit:",
            },
            {
              type: "table",
              head: ["Item unit", "What is measured"],
              rows: [
                ["m", "The **length** (lines, polylines, arcs, perimeters)."],
                ["m²", "The **area** of closed shapes; for walls or lines with a height (facades), the **area of one face**: length by height, without the doors and windows of the walls."],
                ["m³", "The **volume**: area by height (for walls, without their openings)."],
                ["units", "How many objects there are; if the item is for **doors** or **windows** and the selection is walls, how many doors or windows they have."],
              ],
            },
            {
              type: "p",
              text: "The line stays **linked**: when you move, stretch, scale or erase those objects, the measurement and the item's amount update by themselves (and undo brings them back). The links are saved with the project.",
            },
            {
              type: "note",
              text: "The objects' height (for face areas and volumes) is the walls' own, or comes from the DXF (each object's thickness) or from the JSON (`hz`).",
            },
            {
              type: "img",
              src: shot("cad-viewer"),
              alt: "The budget with the plan on the right and the item's footings highlighted",
              caption: "The viewer on the right is the plan: here, the footings of item 02.001.",
            },
            {
              type: "p",
              text: "In the budget view, the **BIM viewer** on the right shows the project's plan with the picked item's objects highlighted and, below, their ids. A **double click** opens the plan in its tab.",
            },
          ],
        },
        {
          id: "plan-example",
          title: "Example: measuring a partition from the plan",
          blocks: [
            {
              type: "p",
              text: "A partition 5 m long and 2.70 m high with a door, measured in an item in **m²**. Start with an empty plan (**New plan**) and the partition item in the tree (if you don't have it, create it with the unit `m2`).",
            },
            {
              type: "ol",
              items: ["On the **Architecture** tab, press **Wall** (or type `WALL` and Enter).", "Before the first point, type `0.1` and Enter for a 10 cm thickness; then `H` and Enter and `2.7` and Enter for the height.", "Type `0,0` and Enter for the first point, `@5,0` and Enter for the second, and Enter again to finish: a 5 m wall is drawn.", "Press **Door** and click on the wall, on the side it should open to: a 0.825 × 2.03 m door is placed.", "Choose the partition item in the tree, click the wall and press **Link to item**. The measurement line says **11.83 m²**: 5 × 2.70 = 13.50 m² minus the door opening (1.67 m²).", "Press **Window** and click somewhere else on the wall: the measurement drops by itself to **10.39 m²** (the 1.20 × 1.20 m window is subtracted).", "Undo (`U` or the undo button): the window goes away and the measurement is back to 11.83 m²."],
            },
            {
              type: "p",
              text: "The same goes for any object: a closed polyline measures its area in m², a line its length in m, and an item in units of **doors** or **windows** counts the openings of the chosen walls.",
            },
          ],
        },
        {
          id: "plan-sheets",
          title: "PDF sheets: plans ready to print",
          blocks: [
            {
              type: "p",
              text: "**PDF sheets**, on the **Plan** tab, turns the project's plans into **landscape A3 sheets**, one per plan, in a single PDF: the drawing to scale, a **title block** with the project name, the plan name, the scale, the sheet number (`01/10`), the date and the units, and a **scale bar**. Walls come out filled in grey with their faces, doors and windows; texts and dimensions keep their layer colour (white and yellow turn black so they show on paper).",
            },
            {
              type: "img",
              src: shot("laminas"),
              alt: "A3 sheet of the sample house's ground floor, with dimensions, rooms, title block and scale bar",
              caption: "The sample project's ground floor, at 1:75. The scale is chosen for you: the largest standard one (1:20, 1:25, 1:50, 1:75, 1:100…) at which the plan fits with room around it.",
            },
            {
              type: "ul",
              items: [
                "The PDF holds every plan in the project, in order; the **3D model** plan (or any other) can be left out from the API.",
                "The sheets are vector graphics: they zoom without losing quality and their text can be searched.",
                "From the API, `POST /api/v1/export` with `\"format\": \"plans-pdf\"` makes the same PDF (with `plans` to choose the plans and `scale` to fix the scale) and `\"format\": \"plan-png\"` exports one sheet as PNG (with `dpi` and `number`; with `item`, the objects that measure that item are drawn in orange). If the destination folder does not exist, it is created.",
                "The website has a whole **sample project** with its ten sheets, the 3D view, the budget, the schedule and the documents, to download: [Sample projects](/en/examples/casa-mediterranea).",
              ],
            },
          ],
        },
        {
          id: "plan-files",
          title: "DXF, DWG and JSON",
          blocks: [
            {
              type: "ul",
              items: [
                "**DXF**: reads lines, polylines (with arcs), circles, arcs, ellipses, splines, texts, dimensions, points, solids and inserted blocks (arrays too), with their layers, colors and units. On export each object keeps its BIM element, which comes back when it is read; walls are written drawn (faces, jambs, doors and windows) with their height.",
                "**DWG**: a closed format; opening it needs a free converter installed, **ODA File Converter** (opendesign.com) or **LibreDWG**. Without one, the app says what to install. You can also save it as DXF from your CAD program.",
                "**JSON**: the ERPSqlite CAD format, with its layers and objects (walls too, with their thickness and openings) or with operations.",
              ],
            },
          ],
        },
        {
          id: "plan-json",
          title: "Drawing with JSON (and with an AI)",
          blocks: [
            {
              type: "p",
              text: "**Draw with JSON** opens an editor with a sample. The JSON has a message and a list of **operations** run in order: `layer` (create a layer), `current_layer`, `add` (draw objects), `move`, `copy`, `rotate`, `scale`, `mirror`, `set` (change layer, color, BIM element, text, height or material) and `delete`. Sizes are in metres and angles in degrees.",
            },
            {
              type: "code",
              code: "{\"message\": \"A room\", \"ops\": [\n  {\"op\": \"layer\", \"name\": \"Partitions\", \"color\": 8},\n  {\"op\": \"add\", \"entities\": [\n    {\"t\": \"wall\", \"p\": [[0,0],[6,0],[6,4],[0,4]], \"cl\": true, \"hz\": 2.7,\n     \"xd\": {\"th\": 0.2, \"ops\": [\n       {\"k\": \"door\", \"at\": 1, \"w\": 0.825, \"h\": 2.03},\n       {\"k\": \"window\", \"at\": 15, \"w\": 1.2, \"h\": 1.2, \"sill\": 0.9}]}},\n    {\"t\": \"dim\", \"p\": [[0,0],[6,0],[3,-0.8]]}\n  ]}\n]}",
            },
            {
              type: "p",
              text: "A wall (`wall`) has the points of its axis and, in `xd`, its thickness (`th`) and openings (`ops`): `k` is `door` or `window`, `at` the distance from its centre to the first axis point, `w` and `h` its width and height and `sill` the sill height; `sd: -1` opens the door to the other side and `hg: \"e\"` puts the hinge at the end.",
            },
            {
              type: "p",
              text: "**Copy the instructions for the AI** copies the format description: paste it into your AI with what you want drawn (“an 8 × 5 m shop with two doors”) and paste its answer into the editor. What it draws stays selected, ready to move or link to an item.",
            },
            {
              type: "img",
              src: shot("cad-json"),
              alt: "A room drawn from the sample JSON",
              caption: "The sample JSON, drawn: walls with their doors and window, a dimension and a label.",
            },
          ],
        },
      ],
    },
    // ------------------------------------------------------------------ 4
    {
      slug: "resources",
      title: "Resources, price bank and margins",
      summary: "Add materials, labor, equipment and subcontracts, change prices across the project and set margins.",
      sections: [
        {
          id: "add",
          title: "Add resources to an item",
          blocks: [
            {
              type: "p",
              text: "Inside an item, the **Resources & prices** tab adds a **Material**, **Labor**, **Equipment**, a **Subcontract** or **Auxiliary means %**. **From the price bank** opens the list of the resources the project already has, to add one without repeating it.",
            },
          ],
        },
        {
          id: "bank",
          title: "The price bank",
          blocks: [
            {
              type: "p",
              text: "**Price bank** (in the ribbon or in **View**) lists every resource of the project, filtered by **All**, **Materials**, **Labor**, **Equipment**, **Subcontracts** or **Other**, with how many items use it, the quantity in the project and the amount in the project. Change a price here and it changes in every item that uses it.",
            },
            {
              type: "img",
              src: shot("bank"),
              alt: "The price bank",
              caption: "The price bank: a price changed here changes in the whole project.",
            },
            {
              type: "p",
              text: "**Adjust prices** raises or lowers by a percentage all the prices of a kind of resource at once (for example, every material by 3 %).",
            },
          ],
        },
        {
          id: "data",
          title: "Project data and margins",
          blocks: [
            {
              type: "p",
              text: "**Project data** (in **View** or in **View › Project data…**) keeps the name, owner, currency, **default margin**, **indirect costs**, **overheads**, **industrial profit** and **VAT**. The **Apply this margin to every item** box removes the items' own margins. This is also where you pick the **Calculation type** (Standard or APU) and the AIU percentages (see the APU chapter).",
            },
          ],
        },
      ],
    },
    // ------------------------------------------------------------------ price database
    {
      slug: "price-database",
      title: "The price database",
      summary: "Open a project or a BC3 file as a concept database, see each item's card with its labor and breakdown, and copy chapters, items and resources into the budget.",
      sections: [
        {
          id: "pdb-what",
          title: "What it is",
          blocks: [
            {
              type: "p",
              text: "The **Price database** tab opens a project (`.b30`), a **BC3** file or an Excel workbook on its own, to use it as a **concept database**: it is not opened as a budget, you browse it and copy from it. Its chapters, its items (with their whole breakdown) and its resources go into the open budget with one click. It also works with no budget open: copying creates a new one.",
            },
            {
              type: "img",
              src: shot("pdb"),
              alt: "The Price database tab with an item picked",
              caption: "The sample database: on the left the tree with its search box; on the right the item card (code, unit price, labor and output per day) and its breakdown by group.",
            },
            {
              type: "note",
              text: "It is not the same as the **price bank** (previous chapter): the bank lists the resources of the project you have open; the price database brings concepts from other files.",
            },
          ],
        },
        {
          id: "pdb-open",
          title: "Opening a database",
          blocks: [
            {
              type: "table",
              head: ["Button", "What it does"],
              rows: [
                ["**Open database**", "Pick a `.b30` project, a BC3 file or an Excel workbook and open it as a database. You can also drag the file onto the tree on the left."],
                ["**Open project**", "Uses a copy of the project you are editing as a database (for example, to reuse its items in another budget)."],
                ["**Sample database**", "Opens the Las Acacias building to try it out: 12 items and 27 resources."],
                ["**Copy to budget**", "Copies what is picked in the tree (so do the blue button on the card and a double click on the item)."],
                ["**Close database**", "Removes the picked database from the list."],
              ],
            },
            {
              type: "p",
              text: "You can have several databases open at once: each one is a branch of the tree, with how many items it has. Those that come from a file open again by themselves the next time you go to the tab. The search box filters by code or description in every database at once and keeps the chapters that lead to what it found.",
            },
          ],
        },
        {
          id: "pdb-card",
          title: "An item's card",
          blocks: [
            {
              type: "p",
              text: "When you pick an item, the card shows where it is (the database and its chapters), the **code**, its kind, the description, the long text if it has one and the **unit price**. Below it, a few boxes with figures worked out from the breakdown:",
            },
            {
              type: "table",
              head: ["Box", "How it is worked out"],
              rows: [
                ["**Labor**", "The labor hours per unit of the item (the sum of its labor resources measured in hours). In the sample, 0.800 h/m3."],
                ["**The main trade**", "The labor line with the most hours and what it does in an 8-hour day: 8 ÷ hours per unit. With 0.400 h/m3, 20.00 m3/day."],
                ["**Resources**", "How many lines the breakdown has."],
              ],
            },
            {
              type: "p",
              text: "The table below is the **breakdown by group** (labor, equipment and tools, materials, subcontracts, others), each line with its code, unit, description, yield, price and amount, each group's subtotal and the **direct cost**. If you pick a chapter, the card says how many chapters, items and resources it has and the table lists its lines with quantity, price and amount: double-click a line to open it.",
            },
          ],
        },
        {
          id: "pdb-copy",
          title: "Copying into the budget",
          blocks: [
            {
              type: "table",
              head: ["What you copy", "Where it goes"],
              rows: [
                ["A **chapter**", "Into the chapter shown in the budget, with everything inside (its items with their measurements and breakdown)."],
                ["An **item**", "Into the chapter shown, with its breakdown and text, with **quantity 1** and without the other project's measurements: then type your own."],
                ["A **resource**", "Into the item picked in the budget, with its yield. If no item is picked, the app says so."],
              ],
            },
            {
              type: "p",
              text: "Resources already in the budget with the same code and price are reused, not repeated; if the code exists with different content, the copy comes in under another code (for example `MO001_2`) so nothing you had changes. The status bar says which project you are copying into and, after copying, how many new concepts came in. **Undo** (⌘Z / Ctrl+Z) removes the copy.",
            },
          ],
        },
        {
          id: "pdb-alongside",
          title: "The database alongside the budget (drag and drop)",
          blocks: [
            {
              type: "p",
              text: "**Database alongside** (on the **Home**, **Budget**, **Price database** and **View** tabs), or a click on the **Price database** strip on the right edge (below the BIM viewer's strip when it is folded, or to its right when it is open), puts the price database on the right of the budget, top to bottom, instead of the viewer: its tree with the search box and, below it, the narrow card of what is picked (unit price, labor and output per day). Hide it with the same button or the icon on its title; the app remembers whether you left it open.",
            },
            {
              type: "img",
              src: shot("pdb-side"),
              alt: "The budget with the price database on the right and a chapter highlighted while dragging",
              caption: "Dragging footing 02.001 from the database: the tree's “Instalaciones” chapter is highlighted as the target.",
            },
            {
              type: "table",
              head: ["Drop it on…", "What happens"],
              rows: [
                ["A **chapter** (or the project) in the tree", "The dragged item or chapter goes at the end of that chapter, with one unit."],
                ["An **item** in the tree", "The dragged item goes right after it, in the same chapter. A dragged resource goes inside that item."],
                ["The items **table**", "It goes into the chapter shown (a resource, into the item you are inside)."],
              ],
            },
            {
              type: "p",
              text: "While you drag, the target node is highlighted in blue and the status bar says where to drop. When you drop, the target chapter is picked with the new line; **Undo** removes it. The **Copy** button on the card does the same without dragging, into the chapter shown.",
            },
          ],
        },
        {
          id: "pdb-example",
          title: "Example: a footing from the sample database",
          blocks: [
            {
              type: "ol",
              items: [
                "Create a **new budget** (or open none: one is created when you copy).",
                "On the **Price database** tab, click **Sample database**.",
                "Type **zapata** in the search box (the sample's concepts are written in Spanish) and pick **02.001 Zapata de hormigón armado HA-25**, a reinforced concrete footing: 168.46 €/m3, 0.800 h/m3 of labor and 20.00 m3 per day for the skilled worker (*Oficial 1ª*).",
                "Click **Copy to budget**: the item comes in with its six resources (two labor lines, the concrete pump truck, the concrete, the steel and the ancillary costs).",
                "Go back to the **Budget** tab and type its measurement: the amount is its price times the quantity.",
              ],
            },
          ],
        },
      ],
    },
    // ------------------------------------------------------------------ APU
    {
      slug: "apu",
      title: "APU: unit price analysis",
      summary: "The APU calculation with yield and crew, minor tools, AIU and the standard-format reports (PDF and Excel).",
      sections: [
        {
          id: "standard-or-apu",
          title: "Standard or APU",
          blocks: [
            {
              type: "p",
              text: "Each budget is calculated in one of two ways. The **Standard** calculation adds up the material execution and then adds **overheads**, **industrial profit** and **VAT**. The **APU** calculation (unit price analysis) starts from each item's **direct cost**, with its resources grouped into materials, labor, equipment and tools, subcontracts and transport, and other, and then adds **AIU**: **administration**, **contingencies** and **profit**.",
            },
            {
              type: "p",
              text: "Switch the calculation type with the **APU calculation** button on the **Budget** tab (or **Reports › APU calculation**), or in **Project data › Calculation type**. It is saved with the project in SQLite and can be undone.",
            },
            {
              type: "img",
              src: shot("apu-summary"),
              alt: "The project summary with the APU calculation",
              caption: "The summary with the APU calculation: direct cost, administration, contingencies, profit, subtotal, VAT on profit and total.",
            },
          ],
        },
        {
          id: "yield-crew",
          title: "Yield and crew",
          blocks: [
            {
              type: "p",
              text: "In APU, labor and equipment are worked out from the item's **yield** (how many units are done in one working day) and each line's **crew** (how many people or machines work on it):",
            },
            {
              type: "code",
              code: "quantity = crew × working day ÷ yield\n\n  skilled worker: 1 × 8 h ÷ 12 m3 = 0.6667 h per m3\n  laborer:        2 × 8 h ÷ 12 m3 = 1.3333 h per m3\n  crane:        0.5 × 8 h ÷ 12 m3 = 0.3333 h per m3",
            },
            {
              type: "ol",
              items: [
                "Open the item and go to **BIM properties** at the bottom: enter the **Yield (per working day)**, for example `12`.",
                "In **Breakdown**, enter the **Crew** of each labor or equipment line. The **Quantity** is worked out for you.",
                "If the yield changes, every quantity that comes from a crew changes; quantities typed by hand stay as they are.",
              ],
            },
            {
              type: "img",
              src: shot("apu"),
              alt: "An item's breakdown in the APU calculation",
              caption: "In APU the breakdown is grouped, with the crew, each group's subtotal, the direct cost and the unit price with AIU.",
            },
            {
              type: "note",
              text: "The working day is the hours per day in **Schedule › Calendar** (8 h by default). If the resource is measured in hours (h, hh, hour) the quantity is in hours; if it is measured in days, it is in working days.",
            },
            {
              type: "img",
              src: shot("apu-yield"),
              alt: "The item's yield in its properties",
              caption: "The yield is entered in the item's properties.",
            },
          ],
        },
        {
          id: "minor-tools",
          title: "Minor tools",
          blocks: [
            {
              type: "p",
              text: "**Minor tools**, on the **Resources & prices** tab, adds a percentage of the item's **labor** (5 % by default; change it in the Quantity column). Unlike auxiliary means, which are worked out on all the lines above, minor tools only count labor, and in APU they go in the equipment and tools group.",
            },
          ],
        },
        {
          id: "aiu",
          title: "AIU and VAT",
          blocks: [
            {
              type: "p",
              text: "The AIU percentages are in **Project data**: **APU: administration**, **APU: contingencies** and **APU: profit** (10 %, 5 % and 5 % by default). The **APU: VAT on the profit only** box charges VAT on the profit, as is usual in construction contracts with AIU; unchecked, VAT is charged on the whole subtotal.",
            },
            {
              type: "table",
              head: ["Line", "Calculation", "Example"],
              rows: [
                ["Direct cost", "The sum of the items", "6,140.00"],
                ["Administration (10 %)", "Direct cost × 10 %", "614.00"],
                ["Contingencies (5 %)", "Direct cost × 5 %", "307.00"],
                ["Profit (5 %)", "Direct cost × 5 %", "307.00"],
                ["Subtotal", "Direct cost + AIU", "7,368.00"],
                ["VAT on profit (19 %)", "Profit × 19 %", "58.33"],
                ["Total with VAT", "Subtotal + VAT", "7,426.33"],
              ],
            },
          ],
        },
        {
          id: "reports",
          title: "Standard-format reports",
          blocks: [
            {
              type: "p",
              text: "The **Reports** tab (and the **Reports** menu) produces two reports, each as a **PDF** to print or as **Excel** to keep working on:",
            },
            {
              type: "table",
              head: ["Report", "What it has"],
              rows: [
                ["**APU standard format**", "Each item with its yield, its resources by group (code, description, unit, crew, quantity, price and partial), each group's subtotal, the direct cost, AIU and the unit price."],
                ["**Budget standard format**", "The chapters and their items with item, description, unit, quantity, unit price and total, each chapter's total and the closing: direct cost and AIU in APU, or material execution, overheads and profit in standard, with VAT."],
              ],
            },
            {
              type: "img",
              src: shot("apu-report"),
              alt: "The APU standard format report as a PDF",
              caption: "APU standard format as a PDF: the slab with its yield, its groups, the direct cost, AIU and the unit price.",
            },
            {
              type: "img",
              src: shot("apu-budget"),
              alt: "The Budget standard format report as a PDF",
              caption: "Budget standard format as a PDF, with the APU closing.",
            },
            {
              type: "note",
              text: "The PDFs use the fonts every PDF reader has, on A4 pages with the title, project and date at the top and the page number at the bottom. The Excel files keep the header row fixed and numbers as numbers.",
            },
          ],
        },
      ],
    },
    // ------------------------------------------------------------------ 5
    {
      slug: "copy",
      title: "Several budgets: copy, paste and compare",
      summary: "Work with several open budgets and move chapters and items from one to another.",
      sections: [
        {
          id: "tabs",
          title: "Several open budgets",
          blocks: [
            {
              type: "p",
              text: "Each open budget has its tab below the ribbon. The **+** creates a new one; the **×** closes it (if there are unsaved changes, it asks).",
            },
          ],
        },
        {
          id: "copy-paste",
          title: "Copy and paste between budgets",
          blocks: [
            {
              type: "ol",
              items: [
                "Tick the lines (chapters, items or resources) and press **Copy** (⌘C / Ctrl+C).",
                "Go to the tab of the other budget, choose the chapter (or go into the item, for resources) and press **Paste** (⌘V / Ctrl+V).",
              ],
            },
            {
              type: "p",
              text: "They are copied with everything they hold: subchapters, breakdowns, measurements, BIM links and texts. If a code already exists in the target with other content, the pasted one gets a new code so nothing is overwritten.",
            },
            {
              type: "note",
              text: "The copy also goes to the system clipboard: it can be pasted in another window of the app, even on another computer with the same app. Only chapters and items go in a chapter; resources are pasted inside an item.",
            },
          ],
        },
        {
          id: "paste-bc3",
          title: "Paste a BC3 from a price database",
          blocks: [
            {
              type: "p",
              text: "Web price databases that offer **Copiar BC3** (“Copy BC3”; for example, the one at bim20.com) copy the item with its breakdown in FIEBDC-3 format. Choose a chapter in the app and press **Paste** (⌘V / Ctrl+V): the item comes in with its labor, equipment, materials, auxiliary means and text, at the database price. If a whole BC3 is copied, its chapters are pasted.",
            },
            {
              type: "note",
              text: "It also works with a BC3 opened in a text editor: select its records (~C, ~D, ~T…), copy them and paste them.",
            },
          ],
        },
        {
          id: "compare",
          title: "Compare budgets",
          blocks: [
            {
              type: "p",
              text: "**Compare budgets** puts two budgets side by side: the **source** on the left and the **target** on the right. Tick chapters or items of the source and drag them to the target, or use **Copy** to send them to the chosen chapter of the target.",
            },
            {
              type: "img",
              src: shot("compare"),
              alt: "Compare two budgets",
              caption: "Two budgets side by side: whole chapters and items are dragged, with their measurements and BIM links.",
            },
          ],
        },
      ],
    },
    // ------------------------------------------------------------------ 6
    {
      slug: "files",
      title: "Files: .b30, BC3, Excel and Template 2000",
      summary: "Save and share the project, and import and export the industry formats.",
      sections: [
        {
          id: "sqlite",
          title: "The project in its .b30 file",
          blocks: [
            {
              type: "p",
              text: "**Save** writes the whole project into a **.b30** file (for example `Building.b30`): concepts, breakdowns, measurements, texts, BIM links, margins and the construction schedule with its baseline and tracking. It is a single file, easy to send or to leave in a shared folder; **Open** loads it again as it was. Inside it is a SQLite database, so any SQLite tool can read it.",
            },
            {
              type: "p",
              text: "When you save a new project, the dialog suggests `.b30` and, if you type the name without an extension, adds it. **Open** lists `.b30` files next to BC3 and Excel, and still opens the `.sqlite` and `.db` files saved by earlier versions (saving keeps their name; **Save as** turns them into `.b30`). On macOS the installed app is associated with `.b30` files: a double-click in the Finder opens the budget in its tab.",
            },
          ],
        },
        {
          id: "formats",
          title: "Formats it reads and writes",
          blocks: [
            {
              type: "table",
              head: ["Format", "Import", "Export", "What it holds"],
              rows: [
                ["**BC3 (FIEBDC-3)**", "Yes", "Yes (⌘E / Ctrl+E)", "Concepts, breakdowns with yields and percentages, measurements, texts; character sets 850, 437 and ANSI."],
                ["**BIM30 Excel**", "Yes", "Yes", "A sheet with Code, Nat, Unit, Summary, BudgetQty, Price, Amount, margins and sale, and the measurement lines."],
                ["**Template 2000**", "Yes", "Yes", "The PARTIDA, NAT, UNIDAD, DESCRIPCIÓN, MEDICIÓN, PRECIO and IMPORTE table, with formulas."],
                ["**Schedule XML**", "Yes", "Yes", "Tasks, durations, links, constraints, progress and baseline (chapter 8)."],
              ],
            },
            {
              type: "p",
              text: "**Import BC3/Excel** puts the file inside the chosen chapter; **Open** also opens a BC3 or an Excel file as a new budget. The app tells by itself whether an Excel file is BIM30 or Template 2000 from its header row.",
            },
            {
              type: "p",
              text: "Whole BC3 price databases open too, with tens of thousands of concepts (resources hanging directly from their chapters, as in “Unit prices › Labor”): the tree shows chapters, items and resources, and the price bank lists all of them.",
            },
          ],
        },
        {
          id: "template-2000",
          title: "Template 2000",
          blocks: [
            {
              type: "p",
              text: "It is an Excel file with a seven-column table. Chapters have their code ending in `#`; the row of each item has an empty NAT and its PRECIO is the sum of the amounts of its breakdown; its resources go below it:",
            },
            {
              type: "table",
              head: ["NAT", "Resource"],
              rows: [
                ["MO", "Labor"],
                ["MAT", "Material"],
                ["EQUIPO", "Equipment"],
                ["SUB", "Subcontract"],
                ["%", "Auxiliary means: MEDICIÓN is the base / 100 and PRECIO the percentage"],
                ["PARTIDA", "An item used inside another one"],
                ["OTROS", "Anything else"],
              ],
            },
            {
              type: "p",
              text: "When exporting, the app adds a **NIVEL** column outside the table with the depth of each chapter, so the subchapters come back as they were when the file is imported again.",
            },
          ],
        },
        {
          id: "exact",
          title: "The same totals as the original",
          blocks: [
            {
              type: "p",
              text: "When importing a BC3 or an Excel file, the app recalculates everything from the resources with the same rounding as the source file, and the total matches. A project that comes in as BC3 and goes out as BIM30 Excel, Template 2000, SQLite and BC3 again keeps its chapters and its total.",
            },
          ],
        },
      ],
    },
    // ------------------------------------------------------------------ 7
    {
      slug: "scheduling",
      title: "Construction scheduling",
      summary: "The Gantt chart: durations from yield, links, critical path, constraints and calendar.",
      sections: [
        {
          id: "gantt",
          title: "The Gantt chart",
          blocks: [
            {
              type: "p",
              text: "The **Scheduling** tab of the ribbon (or **View › Schedule (Gantt)**) swaps the table for the construction schedule: on the left each chapter and item with its **Days**, **Start**, **Finish**, **Pred.**, **% Physical** and **Float**; on the right, the bars on the calendar.",
            },
            {
              type: "img",
              src: shot("gantt"),
              alt: "The construction schedule with the Gantt chart",
              caption: "Chapters as black summary bars, critical tasks in red, progress inside each bar, the gray baseline and the status date in blue.",
            },
            {
              type: "ul",
              items: [
                "**Dragging** a bar moves it (it gets a “Start no earlier than” constraint); dragging its right edge changes the duration.",
                "**⌘ / Ctrl + wheel** zooms in and out; **Zoom in** and **Zoom out** do the same from the ribbon.",
                "Weekends and holidays are shaded; on top go the months and the days or weeks depending on the zoom.",
                "Choosing a row in the tree finds it in the Gantt.",
              ],
            },
          ],
        },
        {
          id: "duration",
          title: "Duration from yield",
          blocks: [
            {
              type: "p",
              text: "If you do not type the duration, the app works it out from the hours in the breakdown: for each labor resource (or equipment, if there is no labor), **total hours ÷ (hours per day × crew)**, rounded up, keeping the largest. By default, 8 hours a day and a crew of 2.",
            },
            {
              type: "code",
              code: "Slab 02.002: 468 h of skilled labor ÷ (8 h/day × 2) = 29.25 → 30 days",
            },
            {
              type: "p",
              text: "Type another duration in **Days** to fix it. The **Activity** tab of the bottom panel explains where each value comes from and lets you change the crew of each task.",
            },
          ],
        },
        {
          id: "links",
          title: "Links and lags",
          blocks: [
            {
              type: "p",
              text: "In **Pred.** you type the predecessors of each task, separated by commas: the code, the link type and an optional lag.",
            },
            {
              type: "table",
              head: ["Type", "Means", "Example"],
              rows: [
                ["**FS**", "Finish to start: it starts when the other one finishes", "`02.001` or `02.001FS`"],
                ["**SS**", "Start to start", "`01.001SS+2`"],
                ["**FF**", "Finish to finish", "`03.01.002FF`"],
                ["**SF**", "Start to finish", "`04.001SF`"],
              ],
            },
            {
              type: "p",
              text: "The lag is in working days (`+2`), calendar days (`+7dt`) or a percentage of the predecessor's duration (`+50%`); with a minus sign it is a lead. A chapter as predecessor stands for all its items. **Chain in FS** links the ticked items one after the other. If the links form a loop, the app breaks it and says so in the status bar so you can check the predecessors.",
            },
          ],
        },
        {
          id: "critical",
          title: "Critical path and float",
          blocks: [
            {
              type: "p",
              text: "**Schedule** works out the dates (forward and backward pass). The **total float** is how much a task can slip without delaying the project; those with zero float make up the **critical path**, which **Critical path** paints in red. **Critical only** hides the rest.",
            },
          ],
        },
        {
          id: "constraints",
          title: "Constraints and deadline",
          blocks: [
            {
              type: "p",
              text: "In the **Activity** tab of each task you choose its constraint with a double-click: **As soon as possible**, **As late as possible**, **Must start on**, **Must finish on**, **Start no earlier than**, **Start no later than**, **Finish no earlier than** or **Finish no later than**, with its date.",
            },
            {
              type: "p",
              text: "The **deadline** does not move the task: if it is missed, its float turns negative and the Gantt marks the date with an arrow.",
            },
          ],
        },
        {
          id: "calendar",
          title: "The calendar",
          blocks: [
            {
              type: "p",
              text: "**Calendar** sets the project start, the working days (**Monday to Friday**, **Monday to Saturday** or **Every day**), the holidays (dd/mm/yyyy dates separated by commas), the hours per day and the default crew. Durations and lags in days count only working days.",
            },
          ],
        },
      ],
    },
    // ------------------------------------------------------------------ 8
    {
      slug: "tracking",
      title: "Project tracking",
      summary: "Baseline, status date, progress, resources and leveling, S-curve and earned value.",
      sections: [
        {
          id: "baseline",
          title: "Baseline",
          blocks: [
            {
              type: "p",
              text: "**Save baseline** takes a snapshot of the dates and cost of each task. From then on, the Gantt draws the baseline as a gray bar below each task, to see what has moved. **Clear baseline** removes it.",
            },
          ],
        },
        {
          id: "status",
          title: "Status date and progress",
          blocks: [
            {
              type: "ul",
              items: [
                "**Status date**: the day the tracking refers to (the dashed blue line). With **Reschedule remaining work after it**, the remaining work of late tasks moves after that date.",
                "**% Physical**: what is done of each task; typed in the table or in the activity tab. A started task keeps its actual start.",
                "**Update as scheduled**: gives each task the progress it should have on the status date.",
                "**Actual cost**: what was spent on each task, in its activity tab, for earned value.",
              ],
            },
          ],
        },
        {
          id: "resources",
          title: "Resources and leveling",
          blocks: [
            {
              type: "p",
              text: "The **Resources** tab of the bottom panel lists each resource with its hours and its **Max. units** (how many people or machines there are at once). The histogram shows the load per day and the capacity line; what goes above it is red.",
            },
            {
              type: "img",
              src: shot("gantt-resources"),
              alt: "The resource histogram",
              caption: "The daily load of a resource with its capacity.",
            },
            {
              type: "p",
              text: "Choose a resource, type its **Max. units** and press **Level resources**: the app delays the items that do not fit until the load stays within that maximum, and says how many it moved. **Clear leveling** undoes it.",
            },
          ],
        },
        {
          id: "earned-value",
          title: "S-curve and earned value",
          blocks: [
            {
              type: "p",
              text: "The **S-curve and earned value** tab compares what was planned with what was done and spent, with the curves of the baseline, the current schedule, the earned value and the actual cost, and these indicators:",
            },
            {
              type: "table",
              head: ["Indicator", "What it is"],
              rows: [
                ["**BAC**", "Total budget of the project."],
                ["**PV**", "Planned value: what should be done on the status date, according to the baseline."],
                ["**EV**", "Earned value: the cost of each task times its % physical."],
                ["**AC**", "Actual cost spent."],
                ["**SPI = EV / PV**", "Below 1: the project is late."],
                ["**CPI = EV / AC**", "Below 1: the project costs more than planned."],
                ["**EAC = BAC / CPI**", "What the project will cost in the end if it carries on like this."],
              ],
            },
            {
              type: "img",
              src: shot("gantt-scurve"),
              alt: "The S-curve and earned value",
              caption: "The S-curve with the time and cost indicators.",
            },
          ],
        },
        {
          id: "xml",
          title: "Export and import the schedule",
          blocks: [
            {
              type: "p",
              text: "**Export XML** saves the schedule as an XML file compatible with the usual planning tools: each task with its code, duration, dates, links with their type and lag, constraint, progress and baseline. **Import XML** reads that file and applies it to the items with the same code.",
            },
          ],
        },
      ],
    },
    // ------------------------------------------------------------------ 9
    {
      slug: "certification",
      title: "Work certification",
      summary: "Certify the work done each period: previous, current and to date, the retention and the net amount payable, with their reports.",
      sections: [
        {
          id: "what-is-certification",
          title: "What a certification is",
          blocks: [
            {
              type: "p",
              text: "A **certification** is the valued statement of the work done in a period (usually a month) that is sent to the client to be paid. Each certification only stores the quantity of each item done in its period; from that the app works out the **previous** amount (the sum of the earlier certifications), the **current** one and the amount **to date**, and values them at the budget price.",
            },
            {
              type: "p",
              text: "Everything happens on the **Certification** tab of the ribbon, which opens its own view. Certification works the same in standard and in APU budgets: the summary at the bottom uses the same closing as the budget.",
            },
            {
              type: "img",
              src: shot("cert"),
              alt: "The work certification view",
              caption: "Certification no. 2: previous, current and to date for each item, with the amounts and the summary.",
            },
          ],
        },
        {
          id: "new-certification",
          title: "Creating and browsing certifications",
          blocks: [
            {
              type: "ul",
              items: [
                "**New certification** adds the next one, dated on the schedule status date (or today) and named «Certification N». The view moves to it.",
                "**Previous** and **Next** browse the certifications; the header shows which one it is (No. 2 of 2), its date, its name and the amount certified to date with its percentage of the budget.",
                "**Date and retention** changes the date and the name of the certification (for example «November») and the retention percentage of the project.",
                "**Delete the last** removes the last certification. It is always the last one, so the previous amounts of the others do not change.",
              ],
            },
          ],
        },
        {
          id: "certification-columns",
          title: "The columns: previous, current and to date",
          blocks: [
            {
              type: "table",
              head: ["Column", "What it is"],
              rows: [
                ["**Budget qty**", "The quantity of the item in the budget (its measurement)."],
                ["**Price**", "The price of the item in the budget: the certification is valued with it."],
                ["**Previous**", "What earlier certifications certified."],
                ["**Current**", "What was done in this period. You type it here."],
                ["**To date**", "Previous + current. You can type it too: the app works out the current amount."],
                ["**% done**", "The quantity certified to date over the budget quantity. Type 60 and the item stands at 60 %."],
                ["**Current amt.** and **Amt. to date**", "The quantities times the price. Chapters add up the amounts of their items."],
              ],
            },
            {
              type: "p",
              text: "You can type in any of the three editable columns (**Current**, **To date** or **% done**): the others are recalculated. An empty cell or a zero leaves the item uncertified in the period. As everywhere in the program, **Undo** takes the change back.",
            },
          ],
        },
        {
          id: "quick-certification",
          title: "From progress and all that remains",
          blocks: [
            {
              type: "ul",
              items: [
                "**From progress** certifies in the period what the schedule tracking says: to date, the budget quantity times the **physical %** of each task, minus the previous amount. The certification comes from the same progress as the earned value.",
                "**All that remains** certifies what each item still lacks to reach 100 %: it is the final certification that closes the project.",
              ],
            },
          ],
        },
        {
          id: "certification-summary",
          title: "The summary: retention and net amount payable",
          blocks: [
            {
              type: "p",
              text: "Below the items, the certification summary shows two columns of amounts, the period and to date, with the same closing as the budget (material execution, overheads, industrial profit and VAT in the standard type; direct cost, administration, contingencies, profit and VAT in APU) and two more lines:",
            },
            {
              type: "ul",
              items: [
                "**Retention**: the percentage the client holds back until the work is handed over (5 % by default), on the base before VAT.",
                "**Net amount payable**: the total with VAT minus the retention. It is what gets paid.",
              ],
            },
            {
              type: "p",
              text: "The project **Summary** (View tab) adds a line with the amount certified to date when there are certifications.",
            },
          ],
        },
        {
          id: "certification-reports",
          title: "Certification reports",
          blocks: [
            {
              type: "p",
              text: "**Certification PDF** and **Certification Excel** (also in the Reports menu) print the certification on screen: code, description, unit, previous, current, to date, price and amounts, only for the certified items, with the chapters and their sums, the summary with the retention and the net amount payable, and the percentage certified to date. The PDF repeats the header on every page and numbers the pages; the Excel file keeps the title row frozen.",
            },
            {
              type: "img",
              src: shot("cert-report"),
              alt: "The certification report in PDF",
              caption: "The first page of certification no. 2 in PDF.",
            },
          ],
        },
        {
          id: "certification-sqlite",
          title: "Where it is saved",
          blocks: [
            {
              type: "p",
              text: "Certifications are saved with the project in its **.b30** file (tables `certification` and `certification_line`), with the retention among the project data. If an item code changes, its certifications follow it. BC3 and BIM30 Excel do not carry certifications: to share them, send the `.sqlite` file or the reports.",
            },
          ],
        },
      ],
    },
    // ------------------------------------------------------------------ 10
    {
      slug: "ai-assistant",
      title: "AI assistant",
      summary: "A chat about the open project with the AI you choose (Claude, OpenAI, Gemini, OpenRouter, DeepSeek, Mistral, Groq or Ollama and LM Studio on your computer): summarize, review, explain items, ways to save and write the report. And MCP servers with outside tools.",
      sections: [
        {
          id: "what-ai-does",
          title: "What it does",
          blocks: [
            {
              type: "p",
              text: "The **AI** tab of the ribbon opens a chat with the AI you choose (**Claude**, **GPT**, **Gemini**, a model on your own computer…) which knows the open project: its data, the budget closing, the chapters and items with their quantities, prices and amounts, the selected item with its breakdown and what has been certified. Ask it about a price, ask it to review the budget, explain an item or write a text for the client. The answer appears as it is written.",
            },
            {
              type: "img",
              src: shot("ai-empty"),
              alt: "The empty AI assistant, with its suggestions",
              caption: "The chat when it opens: the box to type in and four suggestions to start with.",
            },
          ],
        },
        {
          id: "api-key",
          title: "The AI service and the key",
          blocks: [
            {
              type: "p",
              text: "The assistant works with **the AI service you choose**, with **your own key**. Press **API key** (AI tab or View menu): first choose the **service**, enter its key and, if needed, its URL; then the app asks the service for its **list of models** so you can pick one (if it gives none, type it by hand). Usage is billed to that service's account, according to what you ask.",
            },
            {
              type: "table",
              head: ["Service", "Key", "Usual model"],
              rows: [
                ["**Anthropic (Claude)**", "platform.claude.com", "`claude-opus-5-5`, with internet MCP tools connected by Anthropic"],
                ["**OpenAI**", "platform.openai.com", "`gpt-5.5`"],
                ["**Google Gemini**", "aistudio.google.com", "`gemini-flash-latest`"],
                ["**OpenRouter**", "openrouter.ai", "`openrouter/auto` (hundreds of models with a single key)"],
                ["**DeepSeek**, **Mistral**, **Groq**", "Each one's console", "`deepseek-chat`, `mistral-large-latest`, `openai/gpt-oss-120b`"],
                ["**Ollama**, **LM Studio** (on this computer)", "No key", "The one you have loaded; the project never leaves the computer"],
                ["**Other OpenAI-compatible**", "If it asks for one", "The one its server reports (enter its URL, for example `https://my-server/v1`)"],
              ],
            },
            {
              type: "p",
              text: "All of them answer live and use the tools of the **MCP servers**: with Claude, the internet ones are connected by Anthropic; with the other services, the app calls the internet ones and the ones on this computer and returns the result to the model. Each service keeps its key, URL and model: when you go back to one, they are still there.",
            },
            {
              type: "ul",
              items: [
                "On macOS the key is saved in the **Keychain**; on Windows, in a file in the settings folder that only the user can read. It never goes in `presupuestos.cfg` or in the project.",
                "If no key is saved, the app uses the service's environment variable, if it exists: `ANTHROPIC_API_KEY`, `OPENAI_API_KEY`, `GEMINI_API_KEY`, `OPENROUTER_API_KEY`, `DEEPSEEK_API_KEY`, `MISTRAL_API_KEY` or `GROQ_API_KEY`.",
                "One key per service: the Gemini or OpenAI one also works for the plan's **AI render**.",
                "**Delete the saved key** removes it from the Keychain or the file.",
              ],
            },
          ],
        },
        {
          id: "asking-ai",
          title: "Asking",
          blocks: [
            {
              type: "p",
              text: "Type in the box at the bottom and press **Enter** (Shift+Enter makes a new line) or the arrow button. The ribbon buttons ask the most common questions:",
            },
            {
              type: "table",
              head: ["Button", "What it asks"],
              rows: [
                ["**Summarize the project**", "What it is, what it costs, which chapters weigh the most and what stands out."],
                ["**Review the budget**", "Items with no price or no quantity, prices out of line with the market, empty chapters and likely mistakes, with their code."],
                ["**Explain the item**", "The item selected in the table: what its breakdown includes, where its price comes from and what to check."],
                ["**Ways to save**", "Concrete ways to lower the cost without losing quality, with the approximate saving."],
                ["**Write the report**", "A short report of the budget for the client."],
              ],
            },
            {
              type: "img",
              src: shot("ai"),
              alt: "An answer from the AI assistant about the project",
              caption: "«Summarize the project»: the AI quotes the chapters and items with their amounts.",
            },
          ],
        },
        {
          id: "ai-answers",
          title: "The answers",
          blocks: [
            {
              type: "ul",
              items: [
                "The answer arrives in parts and shows as it is written. **Stop** (or Esc) cuts it short.",
                "**Copy the answer** copies the last one as clean text, to paste into an email or an item's text.",
                "**New chat** starts over. Each open project has its own chat; the chat is not saved with the project.",
                "If an answer is very long and gets cut off, the app says so below it; ask it to continue.",
              ],
            },
          ],
        },
        {
          id: "ai-mcp",
          title: "MCP servers: outside tools for the AI",
          blocks: [
            {
              type: "p",
              text: "**MCP** servers (Model Context Protocol, Anthropic's open standard) give the AI tools that are not in the app: a supplier's price list, your ERP, a company price database, the project folders… With them you can ask «compare this item's price with the supplier's price list» and the AI checks the tool before answering. They are set up in **MCP servers** (AI tab or View menu).",
            },
            {
              type: "table",
              head: ["Where the server is", "How it works"],
              rows: [
                ["**On the internet** (an `https://` URL)", "The Anthropic API connects it (the MCP connector): the app only sends its address and its token, if required. Its tools are used without asking."],
                ["**On this computer** (a program)", "As in Claude Desktop: the app starts the program (for example `npx -y @modelcontextprotocol/server-filesystem /Users/me/Projects`), reads its tools and offers them to the AI. **It asks before each call**: **Allow**, **Always allow** (for this session) or **No**."],
              ],
            },
            {
              type: "img",
              src: shot("ai-mcp"),
              alt: "The AI assistant with an answer that used two tools of an MCP server",
              caption: "The AI used two tools of the «supplier» server (shown in grey above the answer) to compare the item's price with its price list. At the top right, how many MCP servers are on.",
            },
            {
              type: "table",
              head: ["Window button", "What it does"],
              rows: [
                ["**Add…, Edit…**", "The name, where it is (on the internet or on this computer), the URL or the program with its arguments, the token (if required) and the environment variables (`KEY=value; OTHER=value`)."],
                ["**Turn on / off**", "Keeps it in the list without using it."],
                ["**Test**", "Starts the program (or calls the URL) and tells how many tools it has, or why it does not work."],
                ["**Import from Claude**", "Copies the servers you already use in **Claude Desktop** (`claude_desktop_config.json`) and in **Claude Code** (`~/.claude.json`, also each project's, with their token). claude.ai connectors (Gmail, Calendar…) belong to your Claude account and cannot be imported."],
              ],
            },
            {
              type: "ul",
              items: [
                "The list is saved in `mcp.json`, in the configuration folder, in the same format as Claude Desktop's and readable only by the user (it may hold tokens).",
                "Programs start with your terminal's PATH (Homebrew, nvm…), the first time you ask in the chat, and stay open while the app is.",
                "The answer shows in grey which tools it used («Used supplier · buscar_precio»). What the tools return goes to the AI service with the conversation: connect only servers you trust.",
              ],
            },
          ],
        },
        {
          id: "ai-api",
          title: "API for AI: Claude, ChatGPT and other assistants in the app",
          blocks: [
            {
              type: "p",
              text: "The other way round from the MCP servers above (outside tools for the app's AI), the **API for AI** opens the app itself to an outside assistant: **Claude Code**, **Claude Desktop**, **ChatGPT** or another program can read the open budget and work on it as you do: **draw the plans**, **build the budget** (chapters, items, resources, measurements and prices, or copied from the price database), **schedule it** (start date, durations and links), **write the documents** in Word and Excel, export (PDF, Excel, BC3, Word, PowerPoint, XML, DXF) and save. Every change shows up in the app at once, with the route in the status bar («AI: POST /api/v1/items · Item 02.003 added by the AI»), and is undone with **Undo**.",
            },
            {
              type: "img",
              src: shot("api"),
              alt: "The AI tab with the item an assistant just added through the API",
              caption: "The assistant added the curb to chapter 02 with one API call: it is selected in the tree and in the table, and the status bar says what it did. The **API for AI** button is on the right of the ribbon.",
            },
            {
              type: "table",
              head: ["Part", "What it is"],
              rows: [
                ["**REST API** (`/api/v1`)", "JSON routes: `GET /project`, `GET /tree`, `GET /items?q=`, `POST /items`, `PATCH /items/{code}`, `POST /items/{code}/resources`, `POST /items/{code}/measurements`, `GET /resources`, `GET /plans`, `POST /plans/{n}/draw`, `PUT /plans/{n}/structure`, `POST /plans/{n}/analyze`, `POST /price-databases/copy`, `GET /schedule`, `PATCH /schedule/{code}`, `POST /export` (also the sheets: `plans-pdf` and `plan-png`), `POST /documents`, `POST /render`, `POST /screenshot`, `POST /save`, `POST /undo`… `GET /api/v1` lists them all."],
                ["**MCP server** (`/mcp`)", "The same operations as 36 tools (`draw_plan`, `add_item`, `add_resource`, `update_task`, `create_word_document`…), over HTTP, for Claude Code and other MCP clients."],
                ["**Tokens**", "Each assistant gets in with its own token (`b30_` and 40 digits), with a name, an expiry (30 days, 90 days or never) and, if you want, **read-only**. The app keeps only its fingerprint (SHA-256): the token is shown once, when it is created, and copied for you."],
              ],
            },
            {
              type: "table",
              head: ["In the API for AI window", "What it does"],
              rows: [
                ["**Turn on the API on this computer**", "Opens the server on `127.0.0.1` (port 7130, it can be changed): only this computer can get in. It is remembered when the app closes."],
                ["**New token / Revoke**", "Creates a token or cancels it at once; the list says when it was last used."],
                ["**Copy the guide for the AI**", "Creates a token and copies a guide with the token already in: how to work step by step (plans, budget, schedule, documents), every route, the errors, `curl` examples, the plan's JSON format and how to connect from Claude Code, Claude Desktop and ChatGPT. **Paste it into the chat of any AI** that can make HTTP calls or use MCP."],
                ["**Save the guide…**", "The same, in a `BIM30-API.md` file to give to the assistant or keep."],
                ["**Copy the MCP URL**", "Copies `http://127.0.0.1:7130/mcp`."],
              ],
            },
            {
              type: "p",
              text: "For **Claude Code** one line in the terminal is enough (the guide has it with your token):",
            },
            {
              type: "code",
              code: "claude mcp add --transport http bim30 http://127.0.0.1:7130/mcp \\\n  --header \"Authorization: Bearer b30_…\"",
            },
            {
              type: "ul",
              items: [
                "**Claude Desktop** starts servers as programs: the guide has the block for `claude_desktop_config.json`, which uses the app itself as a bridge (`BIM30_MCP_BRIDGE=1`) to the one that is open. The program's path is at the right of the status bar: one click copies it.",
                "**ChatGPT** and other web assistants cannot reach `127.0.0.1`: they need an HTTPS tunnel (for example `cloudflared`) and the token in the URL. Anyone with that URL gets into your budgets: close the tunnel and revoke the token when you are done.",
                "The app has to be open with the API turned on. If a dialog is open, the call waits; errors come back as JSON (`401` token, `403` read-only, `404` not found, `409` no project open or the price comes from the breakdown).",
                "Tokens are saved in `api-tokens.json`, in the configuration folder, readable only by the user.",
                "**Measure from a plan**: `POST /items/{code}/measurements` with `plan` and `layer` (or `bim` or `ids`) and `measure` (`count`, `length`, `area`, `side`, `volume`, `doors`, `windows`) adds a line linked to the plan, like **Link to item**; `factor` multiplies it (for example by the height).",
                "**Render**: `POST /render` makes the AI render of a plan's 3D view (with `yaw`, `pitch` and `zoom` to frame it) with the user's key, and `GET /render` says when it ends. With `snapshot` and a path it saves just the 3D view, without calling any service.",
                "**Screenshot**: `POST /screenshot` saves the app window as a PNG in the view you ask for (`budget`, `item`, `gantt`, `resources`, `scurve`, `summary`, `bank`, `cert`, `ai`, `plan`, `3d` or `structure`), with the item (`item`), the plan (`plan`), a selection by layer or BIM name, the analysis diagram or the 3D camera; with `item` on a plan, it selects the objects that measure the item. The MCP tool `screenshot` also returns the image: **the AI sees the app**. It works with a read-only token too.",
              ],
            },
          ],
        },
        {
          id: "ai-privacy",
          title: "What is sent",
          blocks: [
            {
              type: "p",
              text: "The chosen AI service receives your questions, the earlier answers of the same chat and a text summary of the project: the data and closing, the chapters and items with quantities, prices and amounts, the selected item with its breakdown and what has been certified. The summary is only sent again when the project changes. No files are sent, except what the files of a folder say when you press **Ask the AI** in its tab; with MCP servers, what their tools return is sent too.",
            },
          ],
        },
        {
          id: "ai-errors",
          title: "If something fails",
          blocks: [
            {
              type: "table",
              head: ["Message", "What to do"],
              rows: [
                ["The API key is missing", "Enter it in **API key**."],
                ["The API key is not valid", "Check it or create another one in that service's console."],
                ["Too many requests or no credit", "Wait a moment or check the account's plan."],
                ["The API is overloaded", "Try again in a few seconds."],
                ["Could not reach the service", "Check the internet connection; with Ollama or LM Studio, that they are running with a model loaded."],
                ["The AI declined to answer", "Rephrase the question."],
                ["«server» could not be used", "In **MCP servers**, press **Test**: it tells whether the program is missing, does not answer or the token is wrong."],
              ],
            },
          ],
        },
      ],
    },
    // ------------------------------------------------------------------ 11
    {
      slug: "license",
      title: "License",
      summary: "Free for learning and non-commercial use; professional use needs a BIM30 license, activated with a key.",
      sections: [
        {
          id: "about",
          title: "About",
          blocks: [
            {
              type: "p",
              text: "**Help → About Construction Budgets** opens a screen with the app and its version, the license it runs under (educational or professional, with the holder), what it does in eight cards and who made it. From there you can go to **License…**, to **bim30.com** or to the **Manual (PDF)**; **Close**, Esc or Enter take you back to the project.",
            },
            {
              type: "img",
              src: shot("about"),
              alt: "The About screen with the version, the license and the app's features",
              caption: "Help → About: the version, the license and what the app does.",
            },
          ],
        },
        {
          id: "two-licenses",
          title: "Educational and professional",
          blocks: [
            {
              type: "p",
              text: "The app's source code is public, but using it comes under two licenses. Both have **every feature**: what changes is what you may use it for.",
            },
            {
              type: "table",
              head: ["License", "For whom", "Cost"],
              rows: [
                ["**Educational**", "Learning, teaching, research and personal non-commercial use: students, teachers, schools, non-profits and public administrations.", "Free, no key"],
                ["**Professional**", "Commercial work: budgets, measurements, certifications or construction schedules for clients, for your company or as a freelancer.", "Paid, with a key in your name"],
              ],
            },
            {
              type: "img",
              src: shot("license"),
              alt: "The License window with the educational license",
              caption: "Help → License…: without a key, the app runs under the educational license.",
            },
          ],
        },
        {
          id: "activate-license",
          title: "Activating the professional license",
          blocks: [
            {
              type: "ol",
              items: [
                "Buy the license at **bim30.com/en/license** (the **Buy a professional license** button in the window). You get a **key** that starts with `BIM30-`.",
                "Open **Help → License…**.",
                "Paste the key into **Professional license key** (line breaks or spaces do not matter) and press **Activate** or Enter.",
              ],
            },
            {
              type: "img",
              src: shot("license-pro"),
              alt: "The License window with a professional license activated",
              caption: "With the license activated: licensee, company, seats, valid until and its number.",
            },
            {
              type: "ul",
              items: [
                "The key carries your details **signed** (Ed25519): the app checks the signature on the computer, **offline**, and sends no data.",
                "It is saved in `presupuestos.cfg` (the `license=` line), with the other preferences. It is not a secret: all it does is show your details.",
                "**Seats** is how many computers may use it at the same time; copy the same key on each one.",
                "**Remove the license** deletes it from this computer (to move it to another one, for example). **Switch to another key** replaces the current one, for example when you renew.",
              ],
            },
          ],
        },
        {
          id: "educational-mark",
          title: "What changes without a professional license",
          blocks: [
            {
              type: "ul",
              items: [
                "The footer of PDF reports says **«Educational license · non-commercial use»**.",
                "The window title and the status bar show the educational license.",
                "Nothing else: every feature, format and report is the same.",
              ],
            },
            {
              type: "note",
              tone: "info",
              text: "If the professional license expires, the app goes back to the educational one (with the mark on PDFs) until you activate the renewed key. Your projects do not change.",
            },
          ],
        },
        {
          id: "source-license",
          title: "The source code",
          blocks: [
            {
              type: "p",
              text: "The code is published under the **PolyForm Noncommercial 1.0.0** license: you may read, change and share it for any non-commercial purpose, always with the license and its copyright notice. The full text is in `LICENSE.md`, inside the download (on macOS, in the app's Contents/Resources).",
            },
          ],
        },
        {
          id: "license-errors",
          title: "If the key does not activate",
          blocks: [
            {
              type: "table",
              head: ["Message", "What to do"],
              rows: [
                ["Paste the key you received…", "The box was empty: paste the whole key."],
                ["The key is not valid", "A piece is missing or a character changed: copy it again in full, from `BIM30-` to the end."],
                ["The key is genuine but expired", "Renew the license and activate the new key."],
              ],
            },
          ],
        },
      ],
    },
    // ------------------------------------------------------------------ 12
    {
      slug: "documents-excel",
      title: "Documents: Excel, Word, PowerPoint, images, PDF and folders",
      summary: "Open, edit and create Excel (xlsx, xls) and CSV workbooks, open, edit and create Word documents (docx, doc), view, present and change PowerPoint presentations (pptx, ppsx, ppt), view and touch up images and read PDFs, in tabs next to the project; take the sum of some cells to an item's measurement, and photos and documents to the item; and link items to folders and files on your computer to see what each one says, search them all and give them to the AI.",
      sections: [
        {
          id: "open-workbook",
          title: "Opening and creating workbooks",
          blocks: [
            {
              type: "p",
              text: "The **Documents** ribbon tab opens spreadsheets **in their own tab**, next to the projects: you can have two budgets and three Excel workbooks open at once and switch between them with one click. Workbooks have the green spreadsheet icon.",
            },
            {
              type: "table",
              head: ["Button", "What it does"],
              rows: [
                ["**Open document**", "Opens an **.xlsx** or **.xlsm** (with its sheets, formulas, column widths and number formats), an Excel 97-2003 **.xls** (with its values) or a **.csv** (with «;», «,» or tab, in UTF-8 or Windows-1252). Also in **File → Open document (Excel, Word, PowerPoint, image, PDF)…**."],
                ["**New workbook**", "An empty workbook with one sheet."],
                ["**Save workbook**", "Saves the xlsx or CSV in place. An .xls or a new workbook is saved as **.xlsx** wherever you choose."],
                ["**Save as**", "Saves it as .xlsx under another name."],
                ["**AutoSum**", "Writes `=SUM(…)` under the selection (or, with a single cell, of the numbers above it)."],
                ["**New sheet / Delete sheet**", "Adds a sheet or removes the one in view (after confirming). Double-click a sheet tab to rename it."],
                ["**Link to item**", "Takes the sum of the selection to the measurement of the item selected in the project (see below)."],
                ["**Refresh links**", "Reads the sums of the linked measurements again."],
              ],
            },
            {
              type: "img",
              src: shot("book"),
              alt: "An Excel workbook open in its tab with four cells selected",
              caption: "A workbook in its tab: the formula bar, the sheet and, at the bottom, its sheets; in the status bar, the sum, average and count of the selection.",
            },
          ],
        },
        {
          id: "edit-sheet",
          title: "Editing the sheet",
          blocks: [
            {
              type: "ul",
              items: [
                "Type in a cell to start editing it; **Enter** moves down, **Tab** moves right and **Esc** cancels. **F2** or a double-click edits what is already there.",
                "Drag or use **Shift + arrows** to select a range; click a column letter or a row number to select all of it. **⌘A / Ctrl+A** selects the whole sheet.",
                "**⌘C / ⌘X / ⌘V** (Ctrl on Windows) copy, cut and paste, also from and to Excel or LibreOffice (as tab-separated text). Pasted formulas shift their references, as in Excel; `$A$1` does not move.",
                "**Delete** clears the selection. **⌘Z / ⌘⇧Z** undo and redo, separately for each workbook.",
                "Numbers use the language's decimal separator (`2.5`), and `15%` is 0.15. Text that starts with `'` stays text (`'0123`).",
              ],
            },
            {
              type: "p",
              text: "Formulas start with `=`, in English or Spanish: `=SUM(B4:B7)`, `=ROUND(AVERAGE(C4:C7),2)`, `=IF(B8>10,\"many\",\"few\")`, `=SUMIF(B4:B7,\">3\",D4:D7)`, `=Notes!A1` or `='Sheet 2'!B3`.",
            },
            {
              type: "table",
              head: ["Functions", "In Spanish"],
              rows: [
                ["SUM, AVERAGE, MIN, MAX, COUNT, COUNTA, PRODUCT, SUMPRODUCT", "SUMA, PROMEDIO, MIN, MAX, CONTAR, CONTARA, PRODUCTO, SUMAPRODUCTO"],
                ["SUMIF, COUNTIF", "SUMAR.SI, CONTAR.SI"],
                ["ROUND, ROUNDUP, ROUNDDOWN, INT, ABS, SQRT, POWER", "REDONDEAR, REDONDEAR.MAS, REDONDEAR.MENOS, ENTERO, ABS, RAIZ, POTENCIA"],
                ["IF, AND, OR, NOT, TRUE, FALSE", "SI, Y, O, NO, VERDADERO, FALSO"],
                ["CONCATENATE and the & operator", "CONCATENAR"],
              ],
            },
            {
              type: "note",
              tone: "info",
              text: "A function the app does not know keeps the value Excel saved. Excel table references (`Table1[[#This Row],[PRICE]]`) and the «precision as displayed» option of workbooks that use it are honoured too: with the Excel files of real projects, every formula gives the same result as in Excel.",
            },
          ],
        },
        {
          id: "link-measurement",
          title: "Taking cells to a measurement",
          blocks: [
            {
              type: "p",
              text: "A measurement can come from an Excel file: for example, the installer sends the electrical panels per floor and the item **Distribution panels** must carry their sum.",
            },
            {
              type: "ol",
              items: [
                "In the workbook's tab, select the cells (for example **B4:B7**). The status bar shows their sum.",
                "Go back to the project's tab and select the item.",
                "In **Measurements**, press **From Excel** (or, from the workbook, **Documents → Link to item**).",
              ],
            },
            {
              type: "p",
              text: "A measurement line is added with the description `Excel Measurements!B4:B7 · electrical-panels.xlsx` and the sum in **Units (N)**; the item's quantity is recalculated.",
            },
            {
              type: "img",
              src: shot("book-link"),
              alt: "The measurement of Distribution panels with a line linked to the Excel file",
              caption: "The linked line (17 panels) next to the lines typed by hand.",
            },
            {
              type: "ul",
              items: [
                "If the open workbook changes, the line **updates itself** when you go back to the project (the status bar says how many changed), and this can be undone.",
                "With the workbook closed, **Refresh links** reads it from disk; if the project was moved to another folder, it looks for the file next to the project.",
                "With a new unsaved workbook, the link moves to its file when it is saved.",
                "The link (file, sheet and cells) is saved with the project in the **.b30** file (table `measurement_link`). In BC3 and Excel BIM30 the line goes out as a normal line with its value.",
              ],
            },
          ],
        },
        {
          id: "images",
          title: "Images: view, rotate, crop",
          blocks: [
            {
              type: "p",
              text: "**Open document** also opens photos and drawings saved as images (**PNG, JPEG, BMP and GIF**) in their own tab. Phone photos come out upright: the orientation stored by the camera is honoured. With an image in front, the **Documents** ribbon tab changes its buttons:",
            },
            {
              type: "table",
              head: ["Button", "What it does"],
              rows: [
                ["**Rotate left / right**", "Rotates the image by 90°."],
                ["**Flip horizontal / vertical**", "Mirrors it."],
                ["**Crop**", "Drag over the image to select a rectangle (its size in pixels is shown) and press Crop: only the selection is kept. Esc clears the selection."],
                ["**Resize**", "Type the new width in pixels (`1200`) or a percentage (`50%`); the height keeps the proportion."],
                ["**Zoom in, Zoom out, Fit, Actual size**", "The zoom. Also ⌘/Ctrl + wheel (towards the pointer), `+`, `-`, `0` (fit) and `1` (actual size); the wheel scrolls and Alt + drag moves the image."],
                ["**Add to item**", "Adds the image to the pictures of the item selected in the project (see below)."],
              ],
            },
            {
              type: "img",
              src: shot("image"),
              alt: "A site photo in its tab with a rectangle selected to crop",
              caption: "An image in its tab: the selection with its size and, at the bottom, the pixels, the zoom and the selection.",
            },
            {
              type: "ul",
              items: [
                "**⌘Z / ⌘⇧Z** undo and redo each change to the image.",
                "**Save** writes PNG or JPEG in place; a BMP or GIF, or **Save as**, is saved as **PNG** (lossless) or **JPEG** (lighter, for photos) wherever you choose.",
              ],
            },
          ],
        },
        {
          id: "pdf",
          title: "PDF: view, find and copy",
          blocks: [
            {
              type: "p",
              text: "**Open document** also opens **PDF** files in their own tab: data sheets, drawings, specifications, supplier quotes or the app's own reports. Pages run one below the other, as in a PDF reader, and the **Documents** ribbon tab shows its buttons:",
            },
            {
              type: "table",
              head: ["Button", "What it does"],
              rows: [
                ["**Zoom in, Zoom out**", "The zoom. Also ⌘/Ctrl + wheel, `+` and `-`."],
                ["**Fit width**", "The page fills the width of the window (also `0`); this is how it opens."],
                ["**Find**", "Looks for a word or a phrase in the whole PDF, ignoring case and accents («distribucion» finds «Distribución»). Matches get a yellow box and the current one an orange box; the status bar says how many there are. Enter or F3 goes to the next one and Shift + Enter goes back."],
                ["**Copy text**", "Copies the text of the page in view, line by line, to paste it into the report, an email or an item's text."],
                ["**Highlight, Note, Box…**", "Annotate the PDF: see the next section."],
                ["**Save**", "Saves the notes in the same PDF (only enabled when there are new or changed notes)."],
                ["**Save as**", "Leaves a copy of the PDF, with its notes, wherever you choose."],
                ["**Add to item**", "Adds the PDF to the documents of the item selected in the project (see below)."],
              ],
            },
            {
              type: "img",
              src: shot("pdf"),
              alt: "The budget as a PDF in its tab with the search matches boxed",
              caption: "A PDF in its tab: the search («cuadros») boxed and, at the bottom, the page, the zoom and the match.",
            },
            {
              type: "ul",
              items: [
                "The wheel scrolls; dragging the page moves it like a hand; the bar on the right jumps anywhere; Page Up / Page Down, Home and End turn the pages.",
                "On macOS pages are drawn by the system's PDF engine; on Windows, by the app's own engine, which reads the text (with its fonts and accents), fills, lines and images (JPEG and uncompressed).",
                "A password-protected or broken PDF does not open and the app says so. A scanned PDF (images only) is shown, but it has no text to find or copy.",
              ],
            },
          ],
        },
        {
          id: "pdf-notes",
          title: "Annotating a PDF: highlights, notes and boxes",
          blocks: [
            {
              type: "p",
              text: "In the **Documents** tab, a PDF also has the buttons to mark it up: highlight some text, leave a note with a comment or draw a box around an area. The marks are saved **inside the same PDF**, as standard annotations, so they show in Acrobat, Preview, Edge or Chrome, and whoever receives it can read, answer or delete them.",
            },
            {
              type: "table",
              head: ["Button", "What it does"],
              rows: [
                ["**Highlight**", "Drag over the text: it is highlighted letter by letter and line by line, as in a PDF reader. Outside the text (a scanned drawing, an image) it highlights the rectangle you drag. The tool stays on until you press Esc or the button again."],
                ["**Note**", "Click where you want to leave it and type the comment. The note icon stays there; when it is selected, its comment shows next to it."],
                ["**Box**", "Drag to draw a box around a row, a dimension or an area of a drawing."],
                ["**Color**", "Yellow, green, blue and pink, in turn: for what you do next and for the selected note. Boxes use a stronger shade (red, green, blue and dark pink)."],
                ["**Delete note**", "Removes the selected note (also Delete)."],
                ["**Copy notes**", "All the notes in the PDF as text, page by page, with the highlighted text in «» and the comment, to paste into an email or site meeting minutes."],
              ],
            },
            {
              type: "img",
              src: shot("pdf-notes"),
              alt: "The budget as a PDF with one item highlighted, one row in a green box and a note with its comment",
              caption: "One item highlighted, another in a green box and a selected note with its comment; at the bottom, how many notes there are and what the selected one says.",
            },
            {
              type: "ul",
              items: [
                "Click a note, highlight or box to select it: the status bar says what it is, which page it is on and its comment. Double-click or Enter changes the comment; ⌘/Ctrl + Z undoes and ⌘/Ctrl + Shift + Z redoes.",
                "**Save** (⌘/Ctrl + S) adds the notes at the end of the same file: what the PDF already had (the content, signatures, forms and links) is not touched. **Save as** leaves a copy with the notes and the tab becomes the copy. If you close the tab with unsaved notes, the app asks.",
                "With the professional license, each note carries the license holder's name as its author.",
                "Notes made with other programs (highlights, underlines, strikethroughs, notes and boxes) are shown and can be deleted or have their comment or color changed. Text boxes from other programs can be deleted, but not changed.",
                "An encrypted PDF can be viewed, but notes cannot be saved in it; the app says so when saving.",
              ],
            },
          ],
        },
        {
          id: "word",
          title: "Word: open, edit and create documents",
          blocks: [
            {
              type: "p",
              text: "**Open document** also opens **Word** documents in their own tab, with the blue icon: the project report, the specifications, a letter to the client or a site record. Pages look as they print (paper size, margins, page breaks) and you type straight onto them.",
            },
            {
              type: "table",
              head: ["Format", "What you can do"],
              rows: [
                ["**.docx** (and .docm)", "Open, edit and save. What the app cannot change (headers and footers, comments, fields, text boxes, charts…) is saved as it was, never lost."],
                ["**.doc** (Word 97-2003)", "Open and edit its text, with its paragraphs and tables; saving turns it into **.docx**."],
              ],
            },
            {
              type: "p",
              text: "The **Documents** ribbon tab switches to the Word buttons:",
            },
            {
              type: "table",
              head: ["Button", "What it does"],
              rows: [
                ["**New Word**", "A blank A4 document with its styles (also **File → New Word document**)."],
                ["**Save, Save as**", "Saves the **.docx** (⌘/Ctrl + S); «Save as» picks another name."],
                ["**Bold, Italic, Underline**", "On the selection or on what you type next (⌘/Ctrl + B, I, U)."],
                ["**Normal, Heading 1, Heading 2**", "The style of the selected paragraphs: headings use the document's own styles, so in Word they show up in the table of contents."],
                ["**Left, Center, Right, Justify**", "The alignment of the selected paragraphs."],
                ["**Bullets, Numbering**", "A bulleted or numbered list (pressing it again removes it)."],
                ["**Table**", "A three-column table after the paragraph, with its header row; the cursor goes to the first cell."],
                ["**Find**", "Finds a word ignoring case and accents and selects it; again, the next one."],
                ["**Add to item**", "Adds the saved document to the selected item, like a PDF or a photo."],
              ],
            },
            {
              type: "img",
              src: shot("word"),
              alt: "The project's budget in Word in its tab, with a chapter heading selected",
              caption: "**Reports → Budget in Word**: the project's budget as a Word document, with the summary by chapter and the overheads, profit and VAT summary, ready to finish.",
            },
            {
              type: "p",
              text: "**Budget in Word** (on the **Reports** ribbon tab and in the **Reports** menu) makes a document with the project name, the owner, the summary by chapter (amount and share of each) and the budget closing (the same as in the report, standard or APU). It is the starting point for the project report or the quote: finish it in the tab and save it like any **.docx**.",
            },
            {
              type: "ul",
              items: [
                "Type as in Word: Enter splits the paragraph, Shift + Enter makes a line break, ⌘/Ctrl + Enter a page break; the arrows, Home/End, Page Up/Page Down and Alt (⌥) + arrow (word by word) move the cursor, and with Shift they select. Double-click selects a word.",
                "Copy, cut and paste text (⌘/Ctrl + C, X, V) with other apps; ⌘/Ctrl + A selects everything; **Undo** and **Redo** remember the latest changes (text typed in one go is undone at once).",
                "Images, tables (with merged and shaded cells), lists, tabs and page breaks are shown. Text is drawn with the system fonts, so a line may wrap at a different place than in Word; the saved file is the same.",
                "⌘/Ctrl + wheel and ⌘/Ctrl + `+` and `-` change the zoom; ⌘/Ctrl + `0` fits the width. The status bar shows the page, the word count and the zoom.",
              ],
            },
          ],
        },
        {
          id: "powerpoint",
          title: "PowerPoint: view, present and change the text",
          blocks: [
            {
              type: "p",
              text: "**Open document** also opens **PowerPoint** presentations in their own tab, with the orange icon: the bid presentation for the client, the site meeting deck or the tender deck. The slide thumbnails are on the left; in the middle, the slide with its text, shapes, tables, images and background, and below it, its notes.",
            },
            {
              type: "table",
              head: ["Format", "What you can do"],
              rows: [
                ["**.pptx** (and .pptm)", "View, present and change the text of boxes and tables. Everything else (animations, transitions, charts, SmartArt, videos…) is saved as it was."],
                ["**.ppsx** (slide show)", "The same; when saved it stays a **.ppsx**, which starts presenting right away in PowerPoint."],
                ["**.ppt** and **.pps** (PowerPoint 97-2003)", "View, find, copy the text and present, with their text, colours, shapes, tables and backgrounds. They are not changed: «Save as» saves a copy."],
              ],
            },
            {
              type: "table",
              head: ["Button", "What it does"],
              rows: [
                ["**Previous, Next**", "Moves between slides (also the arrows, Page Up/Page Down, the space bar or a click on a thumbnail)."],
                ["**Edit text**", "Changes the text of the selected box or cell (or of the first box on the slide): type over it, Enter makes another line and ⌘/Ctrl + Enter or a click outside accepts it; Esc leaves it as it was. Double-click or Enter on a box do the same."],
                ["**Present**", "Full-screen presentation from the current slide (F5); the arrows, the space bar or a click move on and Esc leaves."],
                ["**Find**", "Finds a word ignoring case and accents, in boxes and tables, and goes to its slide with the box selected; again, the next one."],
                ["**Copy text**", "Copies the slide's text (⌘/Ctrl + C copies the selected box's)."],
                ["**Save, Save as, Add to item**", "As with a Word document: saves the presentation and adds it to the selected item."],
              ],
            },
            {
              type: "img",
              src: shot("slides"),
              alt: "The project budget in PowerPoint in its tab, with a cell of the chapter table selected",
              caption: "**Reports → Budget in PowerPoint**: the chapters slide, with a cell selected to change its text; the thumbnails on the left, and the slide and the selection at the bottom.",
            },
            {
              type: "p",
              text: "**Budget in PowerPoint** (in the **Reports** tab and the **Reports** menu) makes a 16:9 presentation with a cover (the project name, the owner and the total), the summary by chapter (amount and share of each, nine per slide) and the budget summary with overheads, profit and VAT. It carries its theme and master, so in PowerPoint you can add slides with the same look.",
            },
            {
              type: "ul",
              items: [
                "**Undo** and **Redo** remember the text changes; saving rewrites only the slides that changed, and the rest of the file stays the same.",
                "Slides are drawn with the system fonts: a line may wrap at a different place than in PowerPoint, but the saved file is the same. Charts and SmartArt show their preview image, or a box with their name.",
              ],
            },
          ],
        },
        {
          id: "item-pictures",
          title: "An item's pictures and documents",
          blocks: [
            {
              type: "p",
              text: "Each item (and each chapter or resource) can carry its photos, drawings, PDFs, Word documents and PowerPoint presentations: progress on site, a construction detail, a material's data sheet, a supplier's quote or a site record.",
            },
            {
              type: "ol",
              items: [
                "Select the item in the project.",
                "Open the image, the PDF, the Word or the PowerPoint file with **Documents → Open document** (save a new one first).",
                "Press **Add to item**.",
              ],
            },
            {
              type: "img",
              src: shot("item-pics"),
              alt: "An item's Pictures and documents tab with a PDF and a photo as thumbnails",
              caption: "At the bottom, the item's **Pictures and documents** tab: the budget as a PDF (its first page) and a photo, as thumbnails.",
            },
            {
              type: "ul",
              items: [
                "Double-click (or Enter) a thumbnail to open it in its tab; **Delete** removes it from the item (the file stays where it is). It can be undone.",
                "The project stores the path of each file in the **.b30** file (table `concept_picture`) and in **BC3**: images in the `~G` record and PDFs, Word and PowerPoint files in the `~F` (documents) record, both read back too. If the project moves to another folder, the files are looked for next to it.",
              ],
            },
          ],
        },
        {
          id: "linked-folders",
          title: "Linked folders and files: what each one says",
          blocks: [
            {
              type: "p",
              text: "An item can also be **linked** to a folder on your computer (the job folder, the photos of a section, a supplier's quotes) or to any file: a DWG drawing, a spreadsheet, a video. They are not copied: the project keeps where they are and the app reads them there every time, so whatever is added to the folder later shows up too.",
            },
            {
              type: "ol",
              items: [
                "Select the item in the project.",
                "Press **Documents → Link folder** (or **Link file**), or right-click in the item's **Pictures and documents** tab, and pick it.",
                "The folder appears in the item with how many files it holds; double-click opens it in its tab.",
              ],
            },
            {
              type: "img",
              src: shot("folder"),
              alt: "The job folder in its tab, with what each file holds",
              caption: "The folder **linked to item 03.01.002** in its tab: every file (also those in subfolders) with its type, size, date and what was taken from it: the pages and words of a PDF or Word file, the slides of a PowerPoint, the sheets and cells with numbers of an Excel workbook and the size and date of each photo.",
            },
            {
              type: "table",
              head: ["File", "What is read"],
              rows: [
                ["PDF", "The pages and their text."],
                ["Word (.docx, .docm, .doc)", "The text, with its tables."],
                ["PowerPoint (.pptx, .ppsx, .ppt, .pps)", "The slides and their texts."],
                ["Excel (.xlsx, .xlsm, .xls) and CSV", "The sheets and what each cell holds (for formulas, the value Excel saved)."],
                ["Photos (JPEG, PNG, BMP, GIF)", "The size in pixels and, for camera or phone photos, when it was taken (EXIF)."],
                ["Text (.txt, .md)", "The text."],
                ["Anything else (DWG, videos, HEIC…)", "The type, size and date; they open with their own program."],
              ],
            },
            {
              type: "table",
              head: ["Button", "What it does"],
              rows: [
                ["**Open file**", "Opens the selected file in its tab (also double-click or Enter); a DWG drawing or a video, with the system program."],
                ["**Show in folder**", "Shows the file in the Finder or in Explorer."],
                ["**Refresh**", "Reads the folder again; what did not change is not read again."],
                ["**Search the files**", "Searches a word in what all the files say and in their names, ignoring case and accents (⌘/Ctrl + F): the files that have it remain, with how many times it appears and a snippet around it. Searching with empty text shows the whole list again."],
                ["**Copy list**", "Copies the list (or what was found) with what each file holds, tab-separated, to paste into Excel."],
                ["**Ask the AI**", "Takes what the files say (or only the ones found) to the assistant's next question."],
                ["**Link to item, Link the file**", "Links the folder, or the selected file, to the item selected in the project."],
              ],
            },
            {
              type: "img",
              src: shot("folder-find"),
              alt: "What was found searching «trench» in the folder files",
              caption: "**Search the files** for «trench»: the quantities workbook, the site notes and a photo (by its name), each with a snippet of what it says.",
            },
            {
              type: "p",
              text: "**Ask the AI** goes to the **AI** tab with a question already written (what the files say and which data are useful for the item: quantities, materials, brands, prices and deadlines), which you can change before sending it. What the files say goes with that question, only once, and the AI says which file each figure comes from. To avoid sending too much, search first: only the files found are sent.",
            },
            {
              type: "img",
              src: shot("item-links"),
              alt: "An item's Pictures and documents tab with a folder, a PDF, a photo and a DWG drawing",
              caption: "The item's **Pictures and documents** tab, with the job folder (and how many files it holds), the PDF data sheet, a photo and a DWG drawing.",
            },
            {
              type: "ul",
              items: [
                "**Open folder** (in **Documents** and in the **File** menu) opens any folder in a tab without linking it. Files are read one by one without blocking the window; meanwhile, their column says «Reading…».",
                "Right-click in the **Pictures and documents** tab: open, show in folder, remove from the item (the folder stays where it is) and link another folder or file.",
                "If a folder or file is no longer there (moved, renamed or on a disconnected drive), its card says so in red; if the project moved to another folder, they are looked for next to it.",
                "The project keeps the links in the **.b30** file and in **BC3** (in the `~F` record, like documents).",
                "Files over 80 MB are not read inside, nor Excel 95 or older .xls files (the list says why).",
              ],
            },
          ],
        },
      ],
    },
    // ------------------------------------------------------------------ 13
    {
      slug: "reports-view",
      title: "Reports and view",
      summary: "The project summary, dark mode, language, the PIN lock and preferences.",
      sections: [
        {
          id: "summary",
          title: "The project summary",
          blocks: [
            {
              type: "p",
              text: "**Reports › Summary** shows the project on one page: name, owner, file and content; the totals (material execution, overheads, industrial profit, contract total, VAT and total); the sale with margins and the profit; the hours; where the money goes by nature and each chapter from cost to sale.",
            },
            {
              type: "img",
              src: shot("summary"),
              alt: "The project summary",
              caption: "The summary: totals, margins and how the cost is split.",
            },
          ],
        },
        {
          id: "dark",
          title: "Light or dark mode",
          blocks: [
            {
              type: "p",
              text: "**View › Dark mode** switches the whole app, Gantt included, to dark colors. The choice is remembered, like the folded panels.",
            },
            {
              type: "img",
              src: shot("dark"),
              alt: "The app in dark mode",
              caption: "Dark mode.",
            },
          ],
        },
        {
          id: "language",
          title: "Language",
          blocks: [
            {
              type: "p",
              text: "The app is in Spanish and English. The first time it follows the system language; the **Idioma / Language** menu switches to the other one and remembers it. The files it exports are the same in both languages.",
            },
          ],
        },
        {
          id: "pin",
          title: "Lock with PIN",
          blocks: [
            {
              type: "p",
              text: "The padlock to the right of the ribbon tabs, **View › Lock** or **⌘L / Ctrl+L** cover the project with a lock screen. The first time you choose a PIN of 4 to 12 digits; **Change PIN** changes it after asking for the current one. While it is locked, no shortcut does anything.",
            },
            {
              type: "img",
              src: shot("lock"),
              alt: "The lock screen",
              caption: "The session locked: the project stays safe until the PIN is typed.",
            },
          ],
        },
        {
          id: "preferences",
          title: "Preferences and local settings",
          blocks: [
            {
              type: "p",
              text: "**View › Preferences** (or **View › Preferences…** in the menu) keeps the **language**, the **calculation type for new projects** (Standard or APU) and **dark mode** in a local settings file. With APU as the default, a new project, the sample and anything opened from BC3 or Excel start in APU; a project saved in SQLite keeps its own. A new language applies when the app is opened again.",
            },
            {
              type: "table",
              head: ["Key", "What it keeps"],
              rows: [
                ["`lang`", "The language: `es` or `en`"],
                ["`calc`", "The calculation for new projects: `standard` or `apu`"],
                ["`dark`, `panel`, `tree`", "Dark mode and the folded panels"],
                ["`pin`", "The encrypted PIN: `pbkdf2$100000$salt$hash` (PBKDF2-HMAC-SHA256 with a random 16-byte salt and 100,000 rounds; never the PIN)"],
              ],
            },
            {
              type: "note",
              text: "The file is `presupuestos.cfg`, in `~/Library/Application Support/DMarlon Studio Demos/` on macOS and in `%APPDATA%\\DMarlon Studio Demos\\` on Windows. A PIN saved by an earlier version still works and moves to the new format the first time you unlock.",
            },
          ],
        },
      ],
    },
    // ------------------------------------------------------------------ 14
    {
      slug: "shortcuts",
      title: "Shortcuts and FAQ",
      summary: "Every keyboard shortcut and answers to the most common questions.",
      sections: [
        {
          id: "shortcuts",
          title: "Keyboard shortcuts",
          blocks: [
            {
              type: "table",
              head: ["Shortcut (macOS / Windows)", "Action"],
              rows: [
                ["⌘N / Ctrl+N", "New: choose what to create (budget, document, sheet, PDF, image or presentation)"],
                ["⌘O / Ctrl+O", "Open"],
                ["⌘S / Ctrl+S", "Save"],
                ["⇧⌘S / Ctrl+Shift+S", "Save as"],
                ["⌘E / Ctrl+E", "Export BC3"],
                ["⌘Z / Ctrl+Z", "Undo"],
                ["⇧⌘Z / Ctrl+Y", "Redo"],
                ["⌘C / Ctrl+C", "Copy"],
                ["⌘V / Ctrl+V", "Paste"],
                ["⌘D / Ctrl+D", "Duplicate"],
                ["⌘F / Ctrl+F", "Filter the tree by code or name"],
                ["⌘L / Ctrl+L", "Lock with PIN"],
                ["Alt+↑", "Up a level (inside an item)"],
                ["Double-click", "Go into an item or chapter"],
                ["⌘ / Ctrl + wheel", "Gantt zoom"],
                ["Enter, Tab, F2, Delete, arrows", "In a workbook sheet: edit and move as in Excel"],
                ["Enter / F3, Page Up / Page Down, Home / End", "In a PDF: the next Find match and turning pages"],
                ["⌘/Ctrl + B, I, U", "In a Word document: bold, italic and underline"],
                ["Shift + Enter, ⌘/Ctrl + Enter", "In a Word document: line break and page break"],
                ["Arrows, Enter / F2, Tab, F5", "In a PowerPoint: change slide, change the box text, the next box and present"],
                ["⌘/Ctrl + F, Enter", "In a folder: search what the files say and open the selected one"],
              ],
            },
          ],
        },
        {
          id: "faq",
          title: "Frequently asked questions",
          blocks: [
            {
              type: "table",
              head: ["Question", "Answer"],
              rows: [
                ["Can I use it at my company without paying?", "To learn or try it out, yes. For professional work (budgets for clients, your company or as a freelancer) you need the professional license: Help → License…."],
                ["Can I add up cells from an Excel file in a measurement?", "Yes: open the Excel file in **Documents**, select the cells and press **Measurements → From Excel** with the item selected. The line updates if the workbook changes."],
                ["How do I share a project?", "Save it and send the `.b30` file; whoever opens it sees the same, with the schedule and the tracking. For another budgeting program, export to BC3."],
                ["Is the imported total the same as the file's?", "Yes: the app recalculates from the resources with the same rounding as the source program, auxiliary means in percent included, and the total comes out the same."],
                ["Why can't I paste resources into a chapter?", "Only chapters and items go in a chapter: go into an item (double-click) and paste there."],
                ["Why does a task have negative float?", "It has a deadline or a constraint that is not met: check its activity tab."],
                ["Where are the preferences kept?", "Light or dark mode, the folded panels, the language, the default calculation and the PIN encrypted with PBKDF2-SHA256 (never the PIN itself) are kept in `presupuestos.cfg`, in the user's configuration folder, with the AI model if it was changed; the AI API key goes in the macOS Keychain (on Windows, in its own file only the user can read); the project, always in its own file."],
              ],
            },
          ],
        },
      ],
    },
  ],
};
