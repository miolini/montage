# Feature Specification: Financial TV Example Template (Bloomberg-style)

**Feature Branch**: `004-create-new-example`  
**Created**: 2025-09-25  
**Status**: Draft  
**Input**: User description: "create new example - with fake financial TV translation where displayed some infographic episode with fake news and financial updates at the bottom. make it good looking like Bloomberg TV. make example rendered for 1 min, at 1080p 60fps"

## Execution Flow (main)
```
1. Parse user description from Input
   → If empty: ERROR "No feature description provided"
2. Extract key concepts from description
   → Identify: actors, actions, data, constraints
3. For each unclear aspect:
   → Mark with [NEEDS CLARIFICATION: specific question]
4. Fill User Scenarios & Testing section
   → If no clear user flow: ERROR "Cannot determine user scenarios"
5. Generate Functional Requirements
   → Each requirement must be testable
   → Mark ambiguous requirements
6. Identify Key Entities (if data involved)
7. Run Review Checklist
   → If any [NEEDS CLARIFICATION]: WARN "Spec has uncertainties"
   → If implementation details found: ERROR "Remove tech details"
8. Return: SUCCESS (spec ready for planning)
```

---

## ⚡ Quick Guidelines
- ✅ Focus on WHAT users need and WHY
- ❌ Avoid HOW to implement (no tech stack, APIs, code structure)
- 👥 Written for business stakeholders, not developers

### Section Requirements
- **Mandatory sections**: Must be completed for every feature
- **Optional sections**: Include only when relevant to the feature
- When a section doesn't apply, remove it entirely (don't leave as "N/A")

### For AI Generation
When creating this spec from a user prompt:
1. **Mark all ambiguities**: Use [NEEDS CLARIFICATION: specific question] for any assumption you'd need to make
2. **Don't guess**: If the prompt doesn't specify something (e.g., "login system" without auth method), mark it
3. **Think like a tester**: Every vague requirement should fail the "testable and unambiguous" checklist item
4. **Common underspecified areas**:
   - User types and permissions
   - Data retention/deletion policies  
   - Performance targets and scale
   - Error handling behaviors
   - Integration requirements
   - Security/compliance needs

---

## User Scenarios & Testing *(mandatory)*

### Primary User Story
A creator wants to generate a one-minute “financial TV” style video with an infographic segment, a top headline, and a bottom ticker showing rotating financial updates, styled similarly to Bloomberg TV.

### Acceptance Scenarios
1. Given the example template, When the creator renders it, Then a 60-second 1920x1080 60fps video is produced with: opening sting (2s), lower-third headline bar, central infographic sequence, and a scrolling ticker with fake financial updates.
2. Given the example template, When no external assets are provided, Then the render completes using built-in generated visuals (color bars, shapes, titles) and embedded fake data.
3. Given the example template, When overriding text (headline, ticker items), Then the render reflects those values throughout the duration.

### Edge Cases
- If headline or ticker text is too long, the layout still renders legibly (text truncation/scrolling behavior).
- If fps or resolution overrides are provided, the duration remains 60s and layout scales.

## Requirements *(mandatory)*

### Functional Requirements
- **FR-001**: System MUST provide a new example template folder under `examples/financial_tv/` with a `timeline.exs` defining a 60s, 1920x1080, 60fps sequence.
- **FR-002**: The template MUST render a headline bar at the top with a primary headline string.
- **FR-003**: The template MUST render a bottom ticker (marquee) cycling through fake financial updates (e.g., indices, FX, commodities).
- **FR-004**: The template MUST include a central infographic episode sequence (e.g., animated bars/pie placeholders) lasting at least 30s.
- **FR-005**: The template MUST render without external assets (self-contained placeholders) and allow optional overrides via environment or params for headline and ticker items. [NEEDS CLARIFICATION: exact override mechanism]
- **FR-006**: The visual style MUST be “business-news-like” (dark theme, accent colors, clean typography) without copying proprietary design elements.
- **FR-007**: The output MUST be exactly 60 seconds (±0.1s tolerance) at 1920x1080, 60 fps.

### Key Entities *(include if feature involves data)*
- Example Template: id "financial_tv", parameters: headline (string), ticker_items (list of strings), theme (map of colors).

---

## Review & Acceptance Checklist
*GATE: Automated checks run during main() execution*

### Content Quality
- [ ] No implementation details (languages, frameworks, APIs)
- [ ] Focused on user value and business needs
- [ ] Written for non-technical stakeholders
- [ ] All mandatory sections completed

### Requirement Completeness
- [ ] No [NEEDS CLARIFICATION] markers remain
- [ ] Requirements are testable and unambiguous  
- [ ] Success criteria are measurable
- [ ] Scope is clearly bounded
- [ ] Dependencies and assumptions identified

---

## Execution Status
*Updated by main() during processing*

- [ ] User description parsed
- [ ] Key concepts extracted
- [ ] Ambiguities marked
- [ ] User scenarios defined
- [ ] Requirements generated
- [ ] Entities identified
- [ ] Review checklist passed

---

*Based on Constitution v1.0.0 - See `.specify/memory/constitution.md`*
