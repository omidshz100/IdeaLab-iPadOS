# Methodology and traceability

Source: Paul Graham, How to Get Startup Ideas (November 2012), https://paulgraham.com/startupideas.html. The app paraphrases its principles; it does not redistribute the full essay.

| Essay section | Initial implementation | Future extension |
| --- | --- | --- |
| Problems | Raw observations, problem records, evidence field | Repeated observation grouping |
| Well | Urgency, early niche and expansion assessment | Structured adoption trials |
| Self | Expertise and buildability criteria | Skills and learning map |
| Noticing | Daily reflection, observation capture without evaluation | Quick capture and PencilKit |
| School | Cross-domain and side-project prompts | Collaborative experiments |
| Competition | Specific unmet need criterion, user interview notes | Competitor comparison matrix |
| Filters | Prompts for boring and difficult problems | Bias reflection history |
| Recipes | Guided discovery prompts, interview and experiment entries | Dedicated experiment templates |
| Organic | Future radar and journal | Longitudinal discovery patterns |

The initial evaluation is a design heuristic, not a prediction. Supported, contradicted and unknown are distinct states. A claim marked supported or contradicted requires an evidence note. Real problem and urgency are critical; a high total never removes that requirement. The weights sum to 100 and are fixed for the initial version.

## Manual acceptance checks (not executed yet)
1. Generate the Xcode project and build for an iPad simulator.
2. Start with empty data, add a raw observation, close and reopen the app, and verify persistence.
3. Create a problem linked to the observation; create an idea linked to the problem.
4. Open evaluation. Verify score and coverage start at zero. Mark a 20-point criterion supported; verify that an empty evidence note blocks saving. Add a note and save; verify score and coverage increase by 20.
5. Mark another 20-point criterion contradicted; verify only coverage increases. Return it to unknown.
6. Create an interview and experiment linked to the idea. Edit and delete entries, checking that linked records remain with parent references cleared.
7. Switch Persian/English, verify right-to-left layout and usable iPad portrait/landscape navigation.
8. Verify no real personal data or API keys are committed to this public repository.
