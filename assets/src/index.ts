import { installAvatarFallback } from "./lib/avatar-fallback";
import { installCopy } from "./lib/copy";
import { installIndeterminate } from "./lib/indeterminate";
import { installPendingGuard } from "./lib/pending";

installPendingGuard();
installAvatarFallback();
installIndeterminate();
installCopy();

export { Accordion } from "./components/accordion";
export { Collapsible } from "./components/collapsible";
export { Drawer } from "./components/drawer";
export { Dropdown } from "./components/dropdown";
export { Header } from "./components/header";
export { Intersect } from "./components/intersect";
export { KnownDate } from "./components/known_date";
export { Modal } from "./components/modal";
export { Navbar } from "./components/navbar";
export { Number } from "./components/number";
export { PinInput } from "./components/pin_input";
export { Popover } from "./components/popover";
export { ScrollArea } from "./components/scroll_area";
export { Select } from "./components/select";
export { Slider } from "./components/slider";
export { Tabs } from "./components/tabs";
export { Tooltip } from "./components/tooltip";
export { hooks } from "./hooks";
