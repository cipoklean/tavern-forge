// Package taverntickets is a minimal starter realm showing how another Gno
// project can import gno.land/p/g1j9c3manpp89kdyhjjqqyugty70kjy5w4sw9y0m/grc1155/v0
// for event passes, quest badges, or loyalty points.
//
// Copy this directory, change the module path in gnomod.toml (and realmPath
// below) to your own namespace, adjust the minting rules, and deploy.
package taverntickets

import (
	"strconv"
	"strings"

	"gno.land/p/g1j9c3manpp89kdyhjjqqyugty70kjy5w4sw9y0m/grc1155/v0"
)

const realmPath = "/r/demo/taverntickets/v0"

var (
	issuer     address
	token      *grc1155.Token
	ledger     *grc1155.PrivateLedger
	userTeller grc1155.Teller
)

func init(cur realm) {
	if prev := cur.Previous(); prev.IsUserCall() && prev.Address().IsValid() {
		issuer = prev.Address()
	}
	token, ledger = grc1155.NewToken(
		"Tavern Tickets", "TKT",
		realmPath+":pass/{id}", 0, cur,
	)
	userTeller = ledger.CallerTeller()
}

// Token exposes the public read + RealmTeller surface for cross-realm
// composability. PrivateLedger stays unexported inside this realm.
func Token() *grc1155.Token {
	return token
}

// Issue mints amount of passID to recipient. Only the deploying issuer can call it.
func Issue(cur realm, to address, passID string, amount int64) {
	if !issuer.IsValid() || cur.Previous().Address() != issuer {
		panic("tickets: only the issuer can mint passes")
	}
	if err := ledger.Mint(to, grc1155.TokenID(passID), amount); err != nil {
		panic("tickets: " + err.Error())
	}
}

// Redeem burns amount of passID held by the caller (e.g. checking in at an event).
func Redeem(cur realm, passID string, amount int64) {
	caller := cur.Previous().Address()
	if err := ledger.Burn(caller, grc1155.TokenID(passID), amount); err != nil {
		panic("tickets: " + err.Error())
	}
}

// Transfer moves amount of passID from the caller to to.
func Transfer(cur realm, to address, passID string, amount int64) {
	caller := cur.Previous().Address()
	if err := userTeller.TransferFrom(0, cur, caller, to,
		grc1155.TokenID(passID), amount); err != nil {
		panic("tickets: " + err.Error())
	}
}

// TransferFrom moves amount of passID from from to to when the caller is from
// or an operator approved by from via SetApprovalForAll.
func TransferFrom(cur realm, from address, to address, passID string, amount int64) {
	if err := userTeller.TransferFrom(0, cur, from, to,
		grc1155.TokenID(passID), amount); err != nil {
		panic("tickets: " + err.Error())
	}
}

// SetApprovalForAll grants or revokes operator control over all passes owned
// by the caller.
func SetApprovalForAll(cur realm, operator address, approved bool) {
	if err := userTeller.SetApprovalForAll(0, cur, operator, approved); err != nil {
		panic("tickets: " + err.Error())
	}
}

// Render serves the home summary ("") and cursor-paginated holder kits
// ("holder/<addr>"). Invalid addresses get a fixed message without echoing input.
func Render(path string) string {
	if path == "" {
		return token.RenderHome()
	}
	parts := strings.Split(path, "/")
	if len(parts) != 2 || parts[0] != "holder" {
		return "Not found.\n"
	}
	addr := address(parts[1])
	if !addr.IsValid() || parts[1] != strings.ToLower(parts[1]) {
		return "Invalid address.\n"
	}

	var b strings.Builder
	b.WriteString("## Passes\n\n")
	after := grc1155.TokenID("")
	found := false
	for {
		ids, bals := token.HoldingsAfter(addr, after, 50)
		if len(ids) == 0 {
			break
		}
		found = true
		for i, id := range ids {
			b.WriteString("- `" + id.String() + "`: " +
				strconv.FormatInt(bals[i], 10) + "\n")
		}
		if len(ids) < 50 {
			break
		}
		after = ids[len(ids)-1]
	}
	if !found {
		b.WriteString("No passes held.\n")
	}
	return b.String()
}
