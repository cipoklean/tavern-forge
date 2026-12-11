package taverntickets

import (
	"strings"
	"testing"

	"gno.land/p/nt/testutils/v0"
	"gno.land/p/nt/uassert/v0"
	"gno.land/p/nt/urequire/v0"
)

func TestIssueTransferRedeemAndRender(cur realm, t *testing.T) {
	issuer = testutils.TestAddress("tickets-issuer")
	alice := testutils.TestAddress("tickets-alice")
	bob := testutils.TestAddress("tickets-bob")
	op := testutils.TestAddress("tickets-op")

	// Non-issuer cannot mint.
	testing.SetRealm(testing.NewUserRealm(alice))
	uassert.AbortsContains(t, cur, "only the issuer", func() {
		Issue(cross(cur), alice, "vip-pass", 2)
	})

	// Issuer mints two pass types to alice.
	testing.SetRealm(testing.NewUserRealm(issuer))
	Issue(cross(cur), alice, "vip-pass", 2)
	Issue(cross(cur), alice, "quest-badge", 1)

	bal, err := Token().BalanceOf(alice, "vip-pass")
	urequire.NoError(t, err)
	uassert.Equal(t, int64(2), bal)

	// Alice transfers one vip-pass to bob and approves op for delegated transfers.
	testing.SetRealm(testing.NewUserRealm(alice))
	Transfer(cross(cur), bob, "vip-pass", 1)
	SetApprovalForAll(cross(cur), op, true)

	// Operator moves alice's quest-badge to bob.
	testing.SetRealm(testing.NewUserRealm(op))
	TransferFrom(cross(cur), alice, bob, "quest-badge", 1)

	// Bob redeems his vip-pass.
	testing.SetRealm(testing.NewUserRealm(bob))
	Redeem(cross(cur), "vip-pass", 1)

	bal, err = Token().BalanceOf(bob, "vip-pass")
	urequire.NoError(t, err)
	uassert.Equal(t, int64(0), bal)
	bal, err = Token().BalanceOf(bob, "quest-badge")
	urequire.NoError(t, err)
	uassert.Equal(t, int64(1), bal)

	// Cursor-paginated Render lists bob's remaining pass and rejects bad paths.
	out := Render("holder/" + bob.String())
	uassert.True(t, strings.Contains(out, "`quest-badge`: 1"))
	uassert.False(t, strings.Contains(out, "vip-pass"))
	uassert.Equal(t, "Invalid address.\n", Render("holder/BAD!!"))
}
