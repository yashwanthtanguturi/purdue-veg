#!/usr/bin/env bash

# Prints vegetarian menus that update already saved under data/.
# Run ./purdue-veg.sh update before day or show.
# An optional meal name, such as Lunch, limits the printout to that meal.

show_menu() {
    local id="$1" day="$2" meal_filter="${3:-}"
    local file="data/${day}/${id}.txt"
    local name
    ensure_locations || true
    name=$(printf '%s\n' "${LOCATIONS_TSV:-}" | awk -F'\t' -v id="$id" '$1 == id { print $2; exit }')

    if [ ! -d "data/${day}" ]; then
        echo "No menu data has been fetched yet. Run ./purdue-veg.sh update first."
        return 1
    fi

    if [ ! -f "$file" ]; then
        echo "No vegetarian menu saved for ${name:-$id} on $day"
        return 1
    fi

    # The first column of each saved line is the meal. Skip this location
    # when the requested meal is not in the file.
    if [ -n "$meal_filter" ] && ! awk -F'\t' -v want="$meal_filter" '$1 == want { found=1; exit } END { exit !found }' "$file"; then
        echo "No $meal_filter vegetarian items for ${name:-$id} on $day"
        return 1
    fi

    echo "== ${name:-$id} ($day) =="
    # menu.sh writes items in API order: meal, then station within that meal.
    # This awk prints a heading only when the meal or station changes, so the
    # file has to stay sorted that way. An unsorted file would attach items
    # to the wrong heading.
    awk -F'\t' -v meal_filter="$meal_filter" '
        meal_filter != "" && $1 != meal_filter { next }
        $1 != meal    { meal = $1; station = ""; print "  " meal }
        $2 != station { station = $2; print "    " station ":" }
                      { print "      - " $3 }
    ' "$file"
}

show_day() {
    local day="$1" meal_filter="${2:-}" found=0
    if [ ! -d "data/${day}" ]; then
        echo "No menu data has been fetched yet. Run ./purdue-veg.sh update first."
        return 1
    fi
    ensure_locations || return 1
    while IFS=$'\t' read -r id name; do
        [ -n "$id" ] || continue
        if [ -f "data/${day}/${id}.txt" ] && { [ -z "$meal_filter" ] || awk -F'\t' -v want="$meal_filter" '$1 == want { found=1; exit } END { exit !found }' "data/${day}/${id}.txt"; }; then
            show_menu "$id" "$day" "$meal_filter"
            found=1
        fi
    done <<< "$LOCATIONS_TSV"
    if [ "$found" -ne 1 ]; then
        if [ -n "$meal_filter" ]; then
            echo "No vegetarian items for $meal_filter on $day"
        else
            echo "No menus saved for $day"
        fi
    fi
}
