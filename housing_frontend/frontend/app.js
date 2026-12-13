const API_BASE = "http://127.0.0.1:5000/api";
const byId = (id) => document.getElementById(id);

const searchForm = byId("search-form");
const orderForm = byId("order-form");
const orderFields = byId("order-fields");
const submitOrder = byId("submit-order");
const description = orderForm.elements.namedItem("description");
const tableWrap = byId("table-wrap");
const listNotice = byId("list-notice");
const resultCount = byId("result-count");
const confirmation = byId("created");
const formStatus = byId("form-status");
const formError = byId("form-error");

const dateFormat = new Intl.DateTimeFormat("en-US", {
  year: "numeric", month: "short", day: "numeric", timeZone: "UTC",
});

let activeSearch;
let appliedFilters = new URLSearchParams();
let lookupsReady = false;
let submitting = false;

function labelFor(value) {
  return value.toLowerCase().split("_")
    .map((word) => word[0].toUpperCase() + word.slice(1)).join(" ");
}

async function api(path, options) {
  let response;
  try {
    response = await fetch(API_BASE + path, options);
  } catch (error) {
    if (error.name === "AbortError") throw error;
    throw new Error("Could not reach the API. Check that the housing backend is running on port 5000.");
  }
  const data = await response.json().catch(() => null);
  if (!response.ok) {
    throw new Error(data?.error || `The API returned HTTP ${response.status}.`);
  }
  if (data === null) throw new Error("The API returned an unreadable response.");
  return data;
}

function fillSelect(form, name, items, valueFor, textFor) {
  const select = form.elements.namedItem(name);
  const previous = select.value;
  select.options.length = 1;
  for (const item of items) {
    select.add(new Option(textFor(item), valueFor(item)));
  }
  if (Array.from(select.options).some((option) => option.value === previous)) {
    select.value = previous;
  }
}

function enableOrderForm() {
  orderFields.disabled = !lookupsReady || submitting;
  submitOrder.disabled = orderFields.disabled;
}

async function loadLookups() {
  byId("lookup-error").hidden = true;
  formStatus.textContent = "Loading form choices…";
  try {
    const data = await api("/lookups");
    fillSelect(searchForm, "property_id", data.properties, (item) => item.property_id, (item) => item.property_name);
    fillSelect(searchForm, "category_id", data.categories, (item) => item.category_id, (item) => item.category_name);
    fillSelect(searchForm, "status", data.statuses, (value) => value, labelFor);
    fillSelect(searchForm, "priority", data.priorities, (value) => value, labelFor);

    fillSelect(orderForm, "unit_id", data.units, (item) => item.unit_id,
      (item) => `${item.property_name} · Unit ${item.unit_number}`);
    fillSelect(orderForm, "resident_code_id", data.residents,
      (item) => item.resident_code_id, (item) => item.resident_code);
    fillSelect(orderForm, "category_id", data.categories, (item) => item.category_id, (item) => item.category_name);
    fillSelect(orderForm, "priority", data.priorities, (value) => value, labelFor);

    lookupsReady = data.units.length > 0 && data.residents.length > 0
      && data.categories.length > 0 && data.priorities.length > 0;
    formStatus.textContent = lookupsReady ? "" : "No form choices are available. Check that the database has seed data.";
  } catch (error) {
    formStatus.textContent = "Form choices are unavailable.";
    byId("lookup-message").textContent = `Could not load filter and form choices. ${error.message}`;
    byId("lookup-error").hidden = false;
  } finally {
    enableOrderForm();
  }
}

function setListNotice(message, state = "neutral") {
  listNotice.className = `notice ${state}`;
  listNotice.hidden = !message;
  listNotice.textContent = message;
}

function element(tag, text, className) {
  const node = document.createElement(tag);
  node.textContent = text;
  if (className) node.className = className;
  return node;
}

function badge(value) {
  const node = element("span", labelFor(value), "badge");
  node.dataset.value = value;
  return node;
}

function orderRow(order) {
  const row = document.createElement("tr");
  const id = element("th", `#${order.work_order_id}`);
  id.scope = "row";

  const location = element("td", order.property_name);
  location.append(element("span", `Unit ${order.unit_number}`, "cell-note"));

  const priority = document.createElement("td");
  priority.append(badge(order.priority));
  const status = document.createElement("td");
  status.append(badge(order.status));

  const submitted = document.createElement("td");
  const timestamp = new Date(order.submitted_at);
  if (order.submitted_at && Number.isFinite(timestamp.getTime())) {
    const date = element("time", dateFormat.format(timestamp));
    date.dateTime = timestamp.toISOString();
    submitted.append(date);
  } else {
    submitted.textContent = "Unavailable";
  }

  row.append(id, location, element("td", order.issue_category), priority, status,
    submitted, element("td", order.technician_code || "Unassigned"));
  return row;
}

async function loadWorkOrders() {
  activeSearch?.abort();
  const controller = new AbortController();
  activeSearch = controller;

  tableWrap.hidden = true;
  resultCount.textContent = "";
  setListNotice("Loading work orders…");

  try {
    const query = appliedFilters.toString();
    const orders = await api(query ? `/work-orders?${query}` : "/work-orders", {
      signal: controller.signal,
    });
    if (controller.signal.aborted) return;
    const rows = byId("order-rows");
    const rendered = document.createDocumentFragment();
    for (const order of orders) rendered.append(orderRow(order));
    rows.textContent = "";
    rows.append(rendered);
    resultCount.textContent = `${orders.length} ${orders.length === 1 ? "work order" : "work orders"}`;
    tableWrap.hidden = orders.length === 0;
    setListNotice(orders.length ? "" : "No work orders match these filters.");
  } catch (error) {
    if (controller.signal.aborted) return;
    setListNotice(`Could not load work orders. ${error.message}`, "error");
    const retry = element("button", "Retry search", "button secondary");
    retry.type = "button";
    retry.addEventListener("click", loadWorkOrders);
    const actions = document.createElement("div");
    actions.append(retry);
    listNotice.append(actions);
  }
}

function showScreen(moveFocus = true) {
  const writing = location.hash === "#new-work-order";
  byId("work-orders").hidden = writing;
  byId("new-work-order").hidden = !writing;
  document.title = `Housing Maintenance · ${writing ? "New Work Order" : "Work Orders"}`;
  document.querySelectorAll("nav a").forEach((link) => {
    if (link.hash === (writing ? "#new-work-order" : "#work-orders")) {
      link.setAttribute("aria-current", "page");
    } else {
      link.removeAttribute("aria-current");
    }
  });
  if (moveFocus) byId(writing ? "new-title" : "search-title").focus();
  if (!writing) loadWorkOrders();
}

searchForm.addEventListener("submit", (event) => {
  event.preventDefault();
  appliedFilters = new URLSearchParams();
  for (const [name, value] of new FormData(searchForm)) {
    if (value) appliedFilters.set(name, value);
  }
  loadWorkOrders();
});

searchForm.addEventListener("reset", () => {
  appliedFilters = new URLSearchParams();
  loadWorkOrders();
});

description.addEventListener("input", () => description.setCustomValidity(""));

orderForm.addEventListener("submit", async (event) => {
  event.preventDefault();
  if (!lookupsReady || submitting) return;

  const fields = new FormData(orderForm);
  const details = fields.get("description").trim();
  if (!details) {
    description.setCustomValidity("Enter a description of the maintenance issue.");
    description.reportValidity();
    return;
  }

  const body = {
    unit_id: Number(fields.get("unit_id")),
    resident_code_id: Number(fields.get("resident_code_id")),
    category_id: Number(fields.get("category_id")),
    description: details,
    priority: fields.get("priority"),
  };

  submitting = true;
  enableOrderForm();
  formError.hidden = true;
  formStatus.textContent = "Creating work order…";

  try {
    const created = await api("/work-orders", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify(body),
    });
    orderForm.reset();
    orderForm.hidden = true;
    byId("created-title").textContent = `Work order #${created.work_order_id} created`;
    byId("created-status").textContent = `Status: ${labelFor(created.status)}`;
    confirmation.hidden = false;
    if (location.hash === "#new-work-order") {
      confirmation.focus();
    } else {
      loadWorkOrders();
    }
  } catch (error) {
    formError.textContent = error.message;
    formError.hidden = false;
  } finally {
    submitting = false;
    enableOrderForm();
    formStatus.textContent = "";
  }
});

byId("create-another").addEventListener("click", () => {
  confirmation.hidden = true;
  orderForm.hidden = false;
  orderForm.elements.namedItem("unit_id").focus();
});

byId("retry-lookups").addEventListener("click", loadLookups);
window.addEventListener("hashchange", () => showScreen());
showScreen(false);
loadLookups();
